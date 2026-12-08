# Annotation-tool — correction chemins features (Nix 2026-12-08 22:53 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

## But
Corriger uniquement les chemins absents lus par `opencode/isa-features.sh` (Features + Test Strategy) :
- `tests/annotation/...` → `api/tests/annotation/...` **seulement si** ce fichier existe déjà sur le disque.
- Un nom seul → `data/annotation/<nom>` **seulement si** ce fichier existe **directement** sous `data/annotation/`.
- **Ne pas** remplacer `tests/annotation/test_export_roundtrip.py` par `test_label_studio_roundtrip.py` : laisser ce nom (renommage non prouvé).
- Ne change pas `opencode/isa-features.sh`. Pas de code produit. Pas de build. Pas de close. Pas de max.

## Méthode (obligatoire, mécanique)
Écriture ISA **uniquement** via `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts replace` (une occurrence unique par appel).
Le manifeste des remplacements est sur `fullrun-prompts` : `antenly/annotation-path-replaces.json`.

Exécute **sans improvisation** :

```bash
set -euo pipefail
cd /home/runner/work/lifeos-ci/lifeos-ci/target
ISA=MEMORY/WORK/2026-11-02-annotation-tool/ISA.md
TOOL=$HOME/.claude/LIFEOS/TOOLS/ISATool.ts
# prompts clone (même job)
CI_ROOT=/home/runner/work/lifeos-ci/lifeos-ci
git -C "$CI_ROOT/ci" fetch --depth 1 origin fullrun-prompts
git -C "$CI_ROOT/ci" show origin/fullrun-prompts:antenly/annotation-path-replaces.json > /tmp/replaces.json
python3 - <<'PY'
import json,subprocess,sys
pairs=json.load(open("/tmp/replaces.json"))
tool="/home/runner/.claude/LIFEOS/TOOLS/ISATool.ts"
isa="MEMORY/WORK/2026-11-02-annotation-tool/ISA.md"
for i,p in enumerate(pairs,1):
    r=subprocess.run(["bun",tool,"replace",isa,"--old",p["old"],"--new",p["new"]],capture_output=True,text=True)
    if r.returncode!=0:
        print(f"FAIL #{i}/{len(pairs)}", r.stderr or r.stdout, file=sys.stderr)
        sys.exit(1)
    if i%50==0 or i==len(pairs):
        print(f"ok {i}/{len(pairs)}")
print("DONE", len(pairs))
PY
git add "$ISA"
git -c user.name='Papa Diop' -c user.email='76528706+LordThiouk@users.noreply.github.com' \
  commit -m "docs(isa): corriger chemins features annotation (Nix 22:53)"
```

## /tmp/task_done.md (une seule écriture, dernier acte)
```bash
printf '%s\n' '{"status":"pass"}' '' "annotation path fix ISATool replaces=$(python3 -c 'import json;print(len(json.load(open(\"/tmp/replaces.json\"))))') SHA=$(git rev-parse --short HEAD) ; test_export_roundtrip.py laissé inchangé" > /tmp/task_done.md
```
Puis arrête-toi.
