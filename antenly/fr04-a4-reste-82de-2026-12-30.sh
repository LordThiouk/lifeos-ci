set -euo pipefail
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
case "$(git rev-parse HEAD)" in 82de2f83*) ;; *) echo "tête inattendue"; exit 1;; esac
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
command -v uv >/dev/null || pip install -q uv || pip install -q --break-system-packages uv
trap 'git checkout -q -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
bun "$OUTIL" verify "$ISA"
run() { ( cd api && uv run --frozen pytest -q "$@" 2>&1 | tail -3 | tee /tmp/p.txt ) >/dev/null; grep -q ' passed' /tmp/p.txt && ! grep -Eq 'failed|error' /tmp/p.txt; grep -oE '[0-9]+ passed' /tmp/p.txt; }
ALL=$(run tests/segmentation)
S13=$(run tests/segmentation/test_coherence.py)
SF=$(run tests/segmentation/test_sortie_finale.py)
SA4=$(run tests/segmentation/test_absorbed.py)
S9=$(run tests/segmentation/test_threshold_state.py)
python3 scripts/check/fr04_threshold_state.py > /tmp/t9.json
grep -q '"verdict": "FROZEN_ALLOWED"' /tmp/t9.json
grep -q '"line": 330' /tmp/t9.json
old=$(grep '^- ISC-13: .*\[@10fc4ce\]$' "$ISA")
[ "$(grep -c . <<<"$old")" = 1 ]
new="- ISC-13: PASS : test_coherence.py $S13 ; tests/segmentation : $ALL. Avant/après 123a269a -> fcd19611 sur 134 fichiers d'entraînement, https://github.com/LordThiouk/lifeos-ci/actions/runs/52624636642 . Chemin predict_manifest : événements 1284 -> 1273 (silences audibles devenus autre, silence 783 -> 610 et autre 501 -> 663, les autre voisins étant réunis) ; silences de 10 s ou plus 25 -> 20, 5 étant audibles, 20/20 en segment ; 68 résidus de 10 s ou plus inchangés ; 0 résidu court coupant un bloc ; 2257 passages pub ou jingle, 0 absorbé ; 453875496 ms, 0 perdue. Chemin analyse_file (job preuves-train) : fichier de chiffres identique à la mesure 52511651991 : 68/68 résidus en segment, 20/20 silences en segment silence, 1273 événements, 453875496 ms, 0 panne"" [@$(git rev-parse --short=7 HEAD)]"
bun "$OUTIL" replace "$ISA" --old "$old" --new "$new"
bun "$OUTIL" tick "$ISA" --isc ISC-9 --evidence "python3 scripts/check/fr04_threshold_state.py -> exit 0, corpus_complete=true, verdict=FROZEN_ALLOWED : 1 mention, ligne 330 (« seuils déjà fixés »), admise car les ISA corpus sont complete (verdict accepté par Papa le 2026-12-30) : https://github.com/LordThiouk/antenly/blob/b3bce318/MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md?plain=1#L330 ; test_threshold_state.py : $S9"
bun "$OUTIL" tick "$ISA" --isc A4 --evidence "Test invariant et deux défauts (répétition refusée, silence audible) : test_sortie_finale.py sur 123a269a 3 failed, 3 passed ; sur la tête $SF. test_absorbed.py : $SA4. Avant/après 123a269a -> fcd19611 (https://github.com/LordThiouk/lifeos-ci/actions/runs/52624636642), 134 fichiers d'entraînement et 6 h d'écoute : 178 et 12 silences audibles convertis, 0 autre changement de classe de passage, 0 frontière déplacée hors des bords de ces silences, 299 et 9 entrées fausses retirées d'absorbed, 13 passages (6,4 s) retrouvés et 0. Blocs : voir la décision du 2026-12-30. Limite : le moteur numpy historique (merge_short_runs, jamais la sortie livrée) ne journalise pas"
bun "$OUTIL" verify "$ISA"
grep -q '^progress: 9/9$' "$ISA"
[ "$(grep -cE '^- \[x\] A[1-4] ' "$ISA")" = 4 ]
[ "$(git diff -U0 -- "$ISA" | grep -E '^-' | grep -vcE '^(--- |-(updated|isa_stamp|progress):)')" = 2 ]
[ "$(git status --porcelain)" = " M $ISA" ]
git add "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): preuves ISC-9 et ISC-13, A4 recochée (décision des 2 blocs : 82de2f83) [skip ci]"
git log --oneline -1
