import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/index.ts';

const utf8 = new TextEncoder();
const valid = { messages: [{ role: 'user', content: 'synthetic focus question' }] };
const key = 'FAKE_KEY_DO_NOT_USE';
const body = (content) => JSON.stringify({ choices: [{ message: { content } }] });
const env = (limit = async () => ({ success: true })) => ({
  DEEPSEEK_API_KEY: key, CHAT_LIMITER: { limit }
});
function request(payload = valid, headers = {}, url = 'https://example.invalid/chat') {
  return new Request(url, {
    method: 'POST', headers: { 'Content-Type': 'application/json', ...headers },
    body: JSON.stringify(payload)
  });
}
async function run({ upstream, loss, input = request(), bindings = env(), status, reply, verify } = {}) {
  const priorFetch = globalThis.fetch;
  let calls = 0;
  globalThis.fetch = async (url, options) => {
    calls++;
    assert.equal(url, 'https://api.deepseek.com/chat/completions');
    assert.equal(options.headers.Authorization, 'Bearer ' + key);
    const parsed = JSON.parse(options.body);
    assert.equal(parsed.model, 'deepseek-flash');
    assert.equal(parsed.stream, false);
    assert.equal(parsed.max_tokens, 700);
    assert.deepEqual(parsed.thinking, { type: 'disabled' });
    assert.deepEqual(parsed.messages.slice(1), valid.messages);
    assert.ok(options.signal instanceof AbortSignal);
    if (loss) throw loss;
    return upstream;
  };
  try {
    const result = await worker.fetch(input, bindings);
    assert.equal(result.status, status);
    assert.equal(result.headers.get('Cache-Control'), 'no-store');
    const parsed = await result.json();
    if (reply !== undefined) assert.deepEqual(parsed, { reply });
    else if (status !== 200) {
      assert.equal(typeof parsed.error, 'string');
      assert.equal(JSON.stringify(parsed).includes(key), false);
      assert.equal(JSON.stringify(parsed).includes('PROVIDER_PRIVATE_MARKER'), false);
    }
    if (verify !== undefined) assert.equal(calls, verify);
    return parsed;
  } finally {
    globalThis.fetch = priorFetch;
  }
}
function chunked(bytes, cuts, onCancel = () => {}, headers = {}) {
  let cursor = 0;
  return new Response(new ReadableStream({
    pull(controller) {
      if (cursor === bytes.length) return controller.close();
      const span = cuts.shift() ?? bytes.length;
      const end = Math.min(bytes.length, cursor + span);
      controller.enqueue(bytes.slice(cursor, end));
      cursor = end;
    },
    cancel: onCancel
  }), { headers });
}

test('Mori actual Worker fetch entry: response / quota / request boundaries', async (t) => {
  await t.test('normal JSON / received whitespace trims', async () => {
    await run({ upstream: new Response(body('  好好休息 🌙  ')), status: 200, reply: '好好休息 🌙', verify: 1 });
  });
  await t.test('UTF-8 scalar fragmented across several byte chunks', async () => {
    const b = utf8.encode(body('你好🌙'));
    await run({ upstream: chunked(b, Array.from({length:b.length},()=>1)), status:200,reply:'你好🌙',verify:1 });
  });
  await t.test('at exact 128KiB response bound', async () => {
    const base=body('ok');
    const b=utf8.encode(base+' '.repeat(128*1024-utf8.encode(base).length));
    await run({upstream:chunked(b,[4096,64000]),status:200,reply:'ok',verify:1});
  });
  await t.test('one byte too long with no declared length; stream cancelled', async () => {
    let cancelled=false; const b=utf8.encode(body('ok')+' '.repeat(128*1024));
    await run({upstream:chunked(b,[65536,65536,1],()=>{cancelled=true}),status:502,verify:1});
    assert.equal(cancelled,true);
  });
  await t.test('deceptive short declared length still reads and bounds stream', async () => {
    const b=utf8.encode(body('ok')+' '.repeat(128*1024));
    await run({upstream:chunked(b,[65536,65536,100],()=>{},{'Content-Length':'8'}),status:502,verify:1});
  });
  await t.test('oversized declared length rejected early with body cancelled', async () => {
    let cancelled=false;
    const b=utf8.encode(body('PROVIDER_PRIVATE_MARKER'));
    await run({upstream:chunked(b,[5],()=>{cancelled=true},{'Content-Length':'131073'}),status:502,verify:1});
    assert.equal(cancelled,true);
  });
  for(const l of ['-1','nan','1e2','1.5','9999999999999999999999999999999']) {
    await t.test('invalid response length '+l,()=>run({upstream:new Response(body('ok'),{headers:{'Content-Length':l}}),status:502,verify:1}));
  }
  await t.test('exact UTF16 boundary (6000 supplementary scalars)',()=>run({upstream:new Response(body('🌙'.repeat(6000))),status:200,reply:'🌙'.repeat(6000),verify:1}));
  await t.test('UTF16 over by one',()=>run({upstream:new Response(body('🌙'.repeat(6000)+'x')),status:502,verify:1}));
  await t.test('whitespace still counts against upstream reply unit limit',()=>run({upstream:new Response(body('x'+' '.repeat(12000))),status:502,verify:1}));
  for(const item of [null,{}, [], {'choices':[]}, {'choices':{}},{'choices':[null]},
    {'choices':[{'message':null}]},{'choices':[{'message':[]}]},
    {'choices':[{'message':{'content':123}}]},{'choices':[{'message':{'content':['x']}}]},
    {'choices':[{'message':{'content':'   '}}]}, {'choices':[{'message':{'content':{}}}]}
  ]) await t.test('malformed reply '+JSON.stringify(item),()=>run({upstream:new Response(JSON.stringify(item)),status:502,verify:1}));
  await t.test('empty body',()=>run({upstream:new Response(null),status:502,verify:1}));
  await t.test('invalid UTF8 raw byte',()=>run({upstream:new Response(new Uint8Array([255,254,128])),status:502,verify:1}));
  await t.test('truncated UTF8 at end of stream',()=>run({upstream:new Response(new Uint8Array([0xf0,0x9f])),status:502,verify:1}));
  await t.test('invalid JSON no provider raw body leaked',()=>run({upstream:new Response('PROVIDER_PRIVATE_MARKER{'),status:502,verify:1}));
  await t.test('mid-stream transport error', async () => {
    const stream = new ReadableStream({start(c){c.enqueue(utf8.encode('{"choices":'));},pull(c){c.error(new Error('PROVIDER_PRIVATE_MARKER'));}});
    await run({upstream:new Response(stream),status:502,verify:1});
  });
  await t.test('mid-stream timeout reports 504', async () => {
    const stream=new ReadableStream({start(c){c.enqueue(utf8.encode('{"choices":'));},pull(c){c.error(new DOMException('PROVIDER_PRIVATE_MARKER','TimeoutError'));}});
    await run({upstream:new Response(stream),status:504,verify:1});
  });
  await t.test('timeout after headers cancels an indefinitely stalled response', async () => {
    const originalTimeout = AbortSignal.timeout;
    let cancelled = false;
    AbortSignal.timeout = () => originalTimeout.call(AbortSignal, 30);
    // A fake upstream that never closes and ignores fetch's AbortSignal:
    // the response reader itself must still cancel and exit.
    const hold = setTimeout(() => {}, 300);
    try {
      const stream = new ReadableStream({
        start(c){c.enqueue(utf8.encode('{"choices":'));},
        pull(){return new Promise(()=>{});},
        cancel(){cancelled = true;}
      });
      await run({upstream:new Response(stream),status:504,verify:1});
      assert.equal(cancelled,true);
    } finally {
      clearTimeout(hold);
      AbortSignal.timeout = originalTimeout;
    }
  });
  await t.test('rejected upstream status body not leaked',()=>run({upstream:new Response('PROVIDER_PRIVATE_MARKER',{status:401}),status:502,verify:1}));
  await t.test('fetch timeout',()=>run({loss:new DOMException('PROVIDER_PRIVATE_MARKER','TimeoutError'),status:504,verify:1}));
  await t.test('fetch other transport failure',()=>run({loss:new Error('PROVIDER_PRIVATE_MARKER'),status:502,verify:1}));
  await t.test('rate denied no fetch',()=>run({bindings:env(async()=>({success:false})),status:429,verify:0}));
  await t.test('rate thrown no fetch',()=>run({bindings:env(async()=>{throw new Error('PROVIDER_PRIVATE_MARKER');}),status:503,verify:0}));
  for (const bad of [null,undefined,{}, {success:1}, {success:'true'}])
    await t.test('bad rate response fails closed '+JSON.stringify(bad),()=>run({bindings:env(async()=>bad),status:503,verify:0}));
  await t.test('missing rate binding',()=>run({bindings:{DEEPSEEK_API_KEY:key},status:503,verify:0}));
  await t.test('missing key',()=>run({bindings:{...env(),DEEPSEEK_API_KEY:''},status:503,verify:0}));
  await t.test('malformed request still rejected',()=>run({input:request({messages:[]}),status:400,verify:0}));
  await t.test('invalid role still rejected',()=>run({input:request({messages:[{role:'system',content:'x'}]}),status:400,verify:0}));
  await t.test('oversized client message still rejected',()=>run({input:request({messages:[{role:'user',content:'x'.repeat(2001)}]}),status:400,verify:0}));
  await t.test('bad request length still rejected',()=>run({input:request(valid,{'Content-Length':'20001'}),status:413,verify:0}));
  await t.test('request extra message fields never forwarded upstream',()=>run({
    input:request({messages:[{...valid.messages[0],health:{heartRate:'PROVIDER_PRIVATE_MARKER'},deviceId:'PROVIDER_PRIVATE_MARKER',tool_calls:[{secret:'PROVIDER_PRIVATE_MARKER'}],name:'PROVIDER_PRIVATE_MARKER',roleId:'PROVIDER_PRIVATE_MARKER'}], metadata:{private:'PROVIDER_PRIVATE_MARKER'}}),
    upstream:new Response(body('ok')),status:200,reply:'ok',verify:1
  }));
  for (const invalid of [null,[],1,'bad',{role:'user',content:['x']}]) {
    await t.test('non-wire message rejects '+JSON.stringify(invalid),()=>run({input:request({messages:[invalid]}),status:400,verify:0}));
  }
  function streamRequest(stream,headers={}) {
    return new Request('https://example.invalid/chat',{method:'POST',body:stream,duplex:'half',headers});
  }
  await t.test('client body fragmented at every byte',async()=>{
    const bytes=utf8.encode(JSON.stringify(valid));
    const stream=chunked(bytes,Array.from({length:bytes.length},()=>1)).body;
    await run({input:streamRequest(stream),upstream:new Response(body('ok')),status:200,reply:'ok',verify:1});
  });
  await t.test('request exactly 20k UTF8 bytes',async()=>{
    const normalized=JSON.stringify(valid);
    const bytes=utf8.encode(normalized+' '.repeat(20000-utf8.encode(normalized).length));
    await run({input:streamRequest(chunked(bytes,[10000]).body),upstream:new Response(body('ok')),status:200,reply:'ok',verify:1});
  });
  await t.test('streaming request above cap cannot reach provider',async()=>{
    let cancelled=false;const bytes=utf8.encode(JSON.stringify(valid)+' '.repeat(20000));
    await run({input:streamRequest(chunked(bytes,[10000,10000,1],()=>{cancelled=true}).body,{'Content-Length':'1'}),status:413,verify:0});
    assert.equal(cancelled,true);
  });
  await t.test('malformed client UTF8 never reaches provider',()=>run({input:streamRequest(new Response(new Uint8Array([255,0,128])).body),status:400,verify:0}));
  for(const bad of ['','1e2','1.5','-1','NaN','9999999999999999999999999'])
    await t.test('invalid client declared length '+bad,()=>run({input:request(valid,{'Content-Length':bad}),status:400,verify:0}));
  await t.test('stalled upload times out and cancels before upstream network',async()=>{
    const originalTimeout=AbortSignal.timeout;
    AbortSignal.timeout=()=>originalTimeout.call(AbortSignal,30);
    let cancelled=false;
    const hold=setTimeout(()=>{},300);
    try {
      const stream=new ReadableStream({start(c){c.enqueue(utf8.encode('{"messages":'));},pull(){return new Promise(()=>{});},cancel(){cancelled=true;}});
      await run({input:streamRequest(stream),status:408,verify:0});
      assert.equal(cancelled,true);
    } finally {clearTimeout(hold);AbortSignal.timeout=originalTimeout;}
  });
  await t.test('route mismatch no fetch',()=>run({input:request(valid,{},'https://example.invalid/other'),status:404,verify:0}));
  await t.test('health response unchanged no fetch',async()=>{
    const prior=globalThis.fetch; globalThis.fetch=()=>{throw Error('unexpected');};
    try {const res=await worker.fetch(new Request('https://example.invalid/health'),env());
      assert.equal(res.status,200);assert.deepEqual(await res.json(),{status:'ok',service:'zhixu-mori-ai'});
    }finally{globalThis.fetch=prior;}
  });
});
