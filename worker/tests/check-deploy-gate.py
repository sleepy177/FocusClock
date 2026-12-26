"""Structural (not GitHub execution) checks of the production-gate candidate."""
from pathlib import Path
import subprocess
import tempfile
import yaml

root=Path(__file__).resolve().parents[2]
p=root/'.github/workflows/deploy-mori-worker.yml'
doc=yaml.load(p.read_text(),Loader=yaml.BaseLoader)
events=doc['on']
assert set(events)=={'workflow_dispatch'}
inputs=events['workflow_dispatch']['inputs']
assert inputs['confirm_production_deploy']=={'description':'Explicitly authorize production deployment and paid smoke test','required':'true','type':'boolean','default':'false'}
assert inputs['expected_sha']['required']=='true' and inputs['expected_sha']['type']=='string'
assert doc['concurrency']['cancel-in-progress']=='false' and doc['concurrency']['group']=='mori-worker-production'
assert doc['permissions']=={'contents':'read'}
verify=doc['jobs']['verify_candidate']; deploy=doc['jobs']['deploy']
assert set(doc['jobs'])=={'verify_candidate','deploy'}
gate="$"+"{{ github.event_name == 'workflow_dispatch' && inputs.confirm_production_deploy == true && inputs.expected_sha == github.sha }}"
assert verify['if']==gate
assert deploy['if']==gate[:-3]+" && needs.verify_candidate.result == 'success' }}"
assert deploy['needs']=='verify_candidate'
assert deploy['environment']=='mori-production'
assert 'secrets.' not in str(verify)
assert [s['run'] for s in verify['steps'] if 'run' in s]==['node --experimental-strip-types --test worker/tests/response-guard.test.mjs']
assert set(deploy['env'])=={'CLOUDFLARE_API_TOKEN','CLOUDFLARE_ACCOUNT_ID','DEEPSEEK_API_KEY'}
runs=[s['run'] for s in deploy['steps'] if 'run' in s]
assert sum("wrangler deploy" in x for x in runs)==1
assert sum("wrangler secret put" in x for x in runs)==1
assert sum("await fetch" in x for x in runs)==1
for command in runs:
    subprocess.run(['bash','-n'],input=command.encode(),check=True,capture_output=True)
    if "node --input-type=module <<'NODE'" in command:
        js=command.split("node --input-type=module <<'NODE'\n",1)[1].rsplit('\nNODE',1)[0]
        subprocess.run(['node','--input-type=module','--check'], input=js.encode(),check=True,capture_output=True)
# Restricted evaluator for the exact conjunctions parsed above; this is a
# deliberately small modeled condition check, not GitHub Actions execution.
def eval_condition(expression, ctx):
    assert expression.startswith("$"+"{{ ") and expression.endswith(" }}")
    for term in expression[4:-3].split(" && "):
        left, right = term.split(" == ", 1)
        x = ctx[left]
        y = (True if right=="true" else right[1:-1] if right.startswith("'") else ctx[right])
        if type(x) is not type(y) or x != y:
            return False
    return True

verify_allowed=set(); deploy_allowed=set()
expected_verify={("workflow_dispatch",True,"correct",s) for s in ["success","failure","skipped"]}
expected_deploy={("workflow_dispatch",True,"correct","success")}
for event in ['push','workflow_dispatch','pull_request']:
    for value in [False,True,'true',None]:
        for supplied in ['correct','wrong','']:
            for passed in ['success','failure','skipped']:
                ctx={"github.event_name":event,"inputs.confirm_production_deploy":value,
                     "inputs.expected_sha":supplied,"github.sha":"correct",
                     "needs.verify_candidate.result":passed}
                case=(event,value,supplied,passed)
                if eval_condition(verify['if'],ctx):verify_allowed.add(case)
                if eval_condition(deploy['if'],ctx):deploy_allowed.add(case)
assert verify_allowed==expected_verify
assert deploy_allowed==expected_deploy
print('Production gate: 108 modeled conditions, strict YAML structure, secret-free test job, bash/Node syntax verified; no Actions run or deploy.')
