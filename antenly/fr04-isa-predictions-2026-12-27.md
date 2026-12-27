# ISA fr-04 : ajouter `--predictions` aux commandes d'ISC-2, 3, 5 et 11 (accord Papa du 2026-12-27)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `9335a12d` (préfixe).
Une seule action : exécuter **tel quel** le script ci-dessous, une fois, depuis la racine du dépôt antenly. Rien d'autre.

Interdits : cocher ou décocher une ISC, modifier un autre fichier que l'ISA, éditer l'ISA autrement que par ce script, lancer un
build, un test, une mesure ou une revue, écrire le carry, réécrire l'historique, pousser, merger, afficher un secret. Si le script
s'arrête, ne le corrige pas : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.

```bash
bash <<'SCRIPT'
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
case "$(git rev-parse HEAD)" in 9335a12d*) ;; *) echo "tête inattendue"; exit 1;; esac
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
trap 'git checkout -- MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md; echo "ÉCHEC, fichiers restaurés"' ERR
set -euo pipefail
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
bun "$OUTIL" verify "$ISA"
python3 - <<'PY'
import subprocess, re
ISA="MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md"
import os
TOOL=["bun",os.environ["OUTIL"],"replace",ISA]
PRED=" --predictions data/annotation/fr04-lots/predictions-test-continu-v1.json"
M="manifest-test-continu-v1.json"
done=0
while True:
    text=open(ISA,encoding="utf-8").read()
    hit=None
    for m in re.finditer(re.escape(M), text):
        ls=text.rfind("\n",0,m.start())+1
        line=text[ls:text.find("\n",m.end())]
        if "--unit=airtime" not in line and "eval.boundaries" not in line: continue
        if text[m.end():].startswith(PRED): continue
        if not re.match(r"(- \[ \] \*\*ISC-(2|3|5|11)\*\*|\| ISC-(2|3|5|11) \||- ISC-(2|3|5|11) →)", line): continue
        a=text.rfind("uv run python -m antenly_api.eval.",0,m.start()); e=m.end()
        # prolonge jusqu'à ce que l'ancien texte soit unique
        while text.count(text[a:e])>1: a-=20
        hit=(text[a:m.end()], text[m.end():e], text[a:e]); break
    if not hit: break
    head,tail,old=hit
    subprocess.run(TOOL+["--old",old,"--new",head+PRED+tail],check=True,stdout=subprocess.DEVNULL)
    done+=1
print("remplacements",done)
assert done == 11, done
PY
bun "$OUTIL" verify "$ISA"
[ "$(git diff --name-only)" = "$ISA" ]
[ "$(grep -cE '^- \[x\] \*\*ISC' "$ISA")" = 3 ]
grep -q '^progress: 3/14$' "$ISA"
grep -q '^phase: build$' "$ISA"
trap - ERR
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): --predictions dans les commandes d'ISC-2, 3, 5 et 11 [skip ci]"
git show --stat HEAD | tail -3
SCRIPT
```

Écris ensuite `/tmp/task_done.md` : première ligne `{"status":"pass"}`, puis la sortie brute du script. Arrête-toi là.
