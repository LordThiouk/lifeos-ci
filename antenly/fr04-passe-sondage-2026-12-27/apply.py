import hashlib, json, os, re, subprocess, sys
here=os.path.dirname(os.path.abspath(__file__))
tool=sys.argv[1]; ops=json.load(open(os.path.join(here,'ops.json'),encoding='utf-8'))
def norm(p):
    t=open(p,encoding='utf-8').read()
    return hashlib.sha256(re.sub(r'^(isa_stamp|updated):.*\n','',t,flags=re.M).encode()).hexdigest()
files=sorted({o[1] for o in ops})
if '--check-before' in sys.argv:
    for f in files: subprocess.run(['bun',tool,'verify',f],check=True)
for o in ops: subprocess.run(['bun',tool,o[0],o[1],*o[2:]],check=True,stdout=subprocess.DEVNULL)
for f in files: subprocess.run(['bun',tool,'verify',f],check=True)
res={f:norm(f) for f in files}
exp=os.path.join(here,'expected.json')
if os.path.exists(exp):
    assert json.load(open(exp))==res,'contenu inattendu'
    print('contenu conforme')
else: json.dump(res,open(exp,'w'))
