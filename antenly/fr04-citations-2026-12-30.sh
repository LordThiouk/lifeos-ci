#!/usr/bin/env bash
set -euo pipefail
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
case "$(git rev-parse HEAD)" in 4b91a8b2*) ;; *) echo "tête inattendue"; exit 1;; esac
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
trap 'git checkout -q -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
bun "$OUTIL" verify "$ISA"
python3 - "$ISA" <<'PY'
import os, subprocess, sys
isa = sys.argv[1]
L = open(isa, encoding="utf-8").read().split("\n")
assert L[74] == "## Decisions"
def change(n, ancien, neuf, fois=1):
    old = L[n - 1]
    assert old.count(ancien) == fois, (n, old.count(ancien))
    subprocess.run(["bun", os.environ["OUTIL"], "replace", isa, "--old", old, "--new", old.replace(ancien, neuf)], check=True)
for n in (99, 130, 185, 194):
    change(n, "`20261102`", "20261102")
change(427, "`agreement-v1.json`", "`data/annotation/review-750/agreement-v1.json`")
change(375, "`api/tests/segmentation/test_speech_music.py`", "test de l'API non construit (intégration conditionnelle non faite)")
change(379, " et, si intégration, `uv run --project api pytest api/tests/segmentation/test_speech_music.py -q`.", " ; l'intégration conditionnelle n'a pas eu lieu et le test de l'API n'a pas été construit.")
PY
bun "$OUTIL" verify "$ISA"
[ "$(git diff --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "7 7" ] || [ "$(git diff --numstat -- "$ISA" | awk '{print ($1<=9 && $2<=9)}')" = 1 ]
[ "$(git status --porcelain)" = " M $ISA" ]
git add "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): citations corrigées dans les Decisions [skip ci]"
git diff --numstat HEAD~1 HEAD
git log --oneline -1
