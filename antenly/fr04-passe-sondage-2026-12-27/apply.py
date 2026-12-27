import hashlib, json, os, re, subprocess, sys
here=os.path.dirname(os.path.abspath(__file__))
tool=sys.argv[1]; ops=json.load(open(os.path.join(here,'ops.json'),encoding='utf-8'))
def norm(p):
    t=open(p,encoding='utf-8').read()
    return hashlib.sha256(re.sub(r'^(isa_stamp|updated):.*\n','',t,flags=re.M).encode()).hexdigest()
files=sorted({o[1] for o in ops})
if '--check-before' in sys.argv:
    bad=[f for f in files if subprocess.run(['bun',tool,'verify',f]).returncode]
    for f in bad:
        assert '-fr-04-' not in f,'signature fr-04 invalide'
        print('IGNOREE (signature invalide avant toute edition, non modifiee) :',f)
    files=[f for f in files if f not in bad]; ops=[o for o in ops if o[1] in files]
for o in ops: subprocess.run(['bun',tool,o[0],o[1],*o[2:]],check=True,stdout=subprocess.DEVNULL)
for f in files: subprocess.run(['bun',tool,'verify',f],check=True)
res={f:norm(f) for f in files}
exp=os.path.join(here,'expected.json')
if os.path.exists(exp):
    ref=json.load(open(exp)); assert all(ref[f]==h for f,h in res.items()),'contenu inattendu'
    print('contenu conforme')
else: json.dump(res,open(exp,'w'))
