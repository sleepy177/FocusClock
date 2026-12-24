"""Build pinned, offline bilingual semantic encoders. No user data or network at runtime."""
import hashlib
import json
import tempfile
from pathlib import Path
from types import MethodType

import coremltools as ct
import numpy as np
import torch
from huggingface_hub import snapshot_download
from transformers import AutoModel, AutoTokenizer

OUT = Path("OfflineModelSource")
LENGTH = 96
MODEL_SPECS = {
    "zh": ("BAAI/bge-small-zh-v1.5", "7999e1d3359715c523056ef9478215996d62a620",
           "354763b9b1357bc9c44f62c6be2276321081ed2567773608c0d0785b61d5a026", "BGEZH"),
    "en": ("BAAI/bge-small-en-v1.5", "5c38ec7c405ec4b44b94cc5a9bb96e735b38267a",
           "3c9f31665447c8911517620762200d2245a2518d6e7208acc78cd9db317e21ad", "BGEEN"),
}
PROTOTYPES = {
    "zh": {
        "start": ["我不知道怎么开始专注", "帮我安排下一轮专注时长", "拖延了很久不想开始", "我想开始学习"],
        "distraction": ["我总是分心", "专注中途总被打断", "学习的时候忍不住看手机", "每次都坚持不到结束"],
        "break": ["我应该休息多久", "学累了想休息一下", "专注结束之后怎么休息", "下一轮之前要不要休息"],
        "planning": ["帮我安排今天的任务", "不知道应该先做什么", "任务太多怎么分配时间", "如何拆分学习计划"],
        "review": ["总结一下最近的专注记录", "这周我表现怎么样", "复盘一下学习时间", "看看我的专注习惯"],
        "outside": ["今天外面天气怎么样", "帮我写一篇小说", "解释什么是黑洞", "我生病了需要诊断", "你好你是谁", "股票应该怎么买", "翻译这段话", "数学题怎么解"],
    },
    "en": {
        "start": ["I don't know how to start focusing", "How long should my next focus session be?", "I keep procrastinating", "I want to start studying"],
        "distraction": ["I keep getting distracted", "My focus sessions keep getting interrupted", "I cannot stop checking my phone while studying", "I never finish a focus session"],
        "break": ["How long should I take a break?", "I need to rest after studying", "What should I do between focus sessions?", "Should I take a break now?"],
        "planning": ["Help me organize today's tasks", "I don't know which task to start with", "How can I prioritize my tasks?", "How do I break down a study plan?"],
        "review": ["Summarize my recent focus history", "How did I do this week?", "Review my study time", "Tell me about my focus habits"],
        "outside": ["What's the weather today?", "Write me a novel", "Explain what a black hole is", "Diagnose my illness", "Hello who are you?", "Which stocks should I buy?", "Translate this paragraph", "Solve a math problem"],
    },
}

class Encoder(torch.nn.Module):
    def __init__(self, model):
        super().__init__()
        self.model = model

    def forward(self, input_ids, attention_mask):
        return self.model(input_ids=input_ids.long(), attention_mask=attention_mask.long(),
                          return_dict=False)[0][:, 0, :]

def main():
    torch.set_num_threads(2)
    OUT.mkdir(exist_ok=True)
    assets = OUT / "CoachAssets"
    assets.mkdir(exist_ok=True)
    manifest = {}
    for lang, (repo, revision, checksum, name) in MODEL_SPECS.items():
        with tempfile.TemporaryDirectory() as temp:
            snapshot_download(repo_id=repo, revision=revision, local_dir=temp,
                              allow_patterns=["config.json", "model.safetensors", "tokenizer.json",
                                              "tokenizer_config.json", "special_tokens_map.json", "vocab.txt"])
            weights = Path(temp) / "model.safetensors"
            with weights.open("rb") as f:
                actual = hashlib.file_digest(f, "sha256").hexdigest()
            if actual != checksum:
                raise ValueError(f"Unverified {lang} model weights: {actual}")
            tok = AutoTokenizer.from_pretrained(temp, local_files_only=True, trust_remote_code=False)
            model = AutoModel.from_pretrained(temp, local_files_only=True, trust_remote_code=False,
                                              use_safetensors=True, attn_implementation="eager").eval()
            # Both pinned encoders are eager BERT. Its default extended
            # attention mask uses float32.finfo.min; in a float16 ML program
            # converting that value to -infinity can yield 0 * -inf (NaN)
            # on unmasked positions. -10000 is finite in FP16 and has the
            # same effectively-zero softmax contribution for padded tokens.
            assert model.config.model_type == "bert"
            def finite_extended_mask(self, attention_mask, input_shape, device=None, dtype=None):
                assert attention_mask.dim() == 2
                mask = attention_mask[:, None, None, :].to(dtype=torch.float32)
                return (1.0 - mask) * -10000.0
            model.get_extended_attention_mask = MethodType(finite_extended_mask, model)
            wrapper = Encoder(model).eval()
            def encode(texts):
                x = tok(texts, return_tensors="pt", padding="max_length", truncation=True, max_length=LENGTH)
                with torch.no_grad():
                    out = wrapper(x["input_ids"], x["attention_mask"])
                    return torch.nn.functional.normalize(out, dim=1).tolist()
            prototypes = []
            for intent, examples in PROTOTYPES[lang].items():
                prototypes += [{"intent": intent, "embedding": emb} for emb in encode(examples)]
            assert len(prototypes) >= 25 and all(len(p["embedding"]) == model.config.hidden_size for p in prototypes)
            assert all(abs(sum(x*x for x in p["embedding"]) - 1) < 0.0001 for p in prototypes)
            # Native runtime uses the identical vocabulary and BERT WordPiece IDs.
            vocab = tok.get_vocab()
            (assets / f"{lang}.json").write_text(
                json.dumps({"vocab": vocab, "prototypes": prototypes}, ensure_ascii=False, separators=(",", ":")),
                encoding="utf-8")
            # Trace on real padded input, then check that a different prompt
            # and attention-mask length still match eager model inference.
            def trace_inputs(text):
                x = tok([text], return_tensors="pt", padding="max_length", truncation=True, max_length=LENGTH)
                return x["input_ids"].to(torch.int32), x["attention_mask"].to(torch.int32)
            sample = trace_inputs(PROTOTYPES[lang]["distraction"][0])
            check = trace_inputs(PROTOTYPES[lang]["outside"][0])
            # Keep one deterministic source-model fixture per language.
            # XCTest compares the actual native tokenizer and Core ML output
            # with these independently generated IDs and FP32 reference.
            reference_text = PROTOTYPES[lang]["distraction"][0]
            (assets / f"{lang}-calibration.json").write_text(json.dumps({
                "text": reference_text,
                "ids": sample[0][0].tolist(),
                "mask": sample[1][0].tolist(),
                "embedding": encode([reference_text])[0],
            }, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
            with torch.no_grad():
                trace = torch.jit.trace(wrapper, sample, strict=False, check_inputs=[check])
                for inputs in (sample, check):
                    eager = wrapper(*inputs)
                    traced = trace(*inputs)
                    assert torch.isfinite(traced).all(), "Traced encoder returned non-finite embedding"
                    torch.testing.assert_close(eager, traced, rtol=1e-4, atol=1e-5)
            core = ct.convert(trace, inputs=[
                ct.TensorType(name="input_ids", shape=(1, LENGTH), dtype=np.int32),
                ct.TensorType(name="attention_mask", shape=(1, LENGTH), dtype=np.int32),
            ], outputs=[ct.TensorType(name="embedding", dtype=np.float32)],
                convert_to="mlprogram", minimum_deployment_target=ct.target.iOS17,
                # A correctly loaded FP16 model misclassified both exact
                # source prototypes on Intel Core ML. Preserve the source
                # precision before considering any smaller representation.
                compute_precision=ct.precision.FLOAT32)
            core.author = "BAAI (FlagEmbedding); converted for FocusClock"
            core.license = "MIT"
            core.short_description = "Local focus-intent semantic encoder; no text generation."
            package = OUT / f"{name}.mlpackage"
            core.save(str(package))
            size = sum(p.stat().st_size for p in package.rglob("*") if p.is_file())
            assert size > 20_000_000, f"Unexpected size for {name}: {size}"
            manifest[lang] = {"repo": repo, "revision": revision, "weights_sha256": checksum,
                              "model_bytes": size, "max_tokens": LENGTH, "precision": "float32"}
            print(f"{name}: {size:,} bytes", flush=True)
    (assets / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    (assets / "LICENSE-BGE.txt").write_text(Path("Scripts/LICENSE-BGE.txt").read_text(), encoding="utf-8")

if __name__ == "__main__":
    main()
