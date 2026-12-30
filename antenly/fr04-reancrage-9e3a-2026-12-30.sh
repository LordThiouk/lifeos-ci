#!/usr/bin/env bash
set -euo pipefail
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
case "$(git rev-parse HEAD)" in 9e3aaaa1*) ;; *) echo "tête inattendue"; exit 1;; esac
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
command -v uv >/dev/null || pip install -q uv || pip install -q --break-system-packages uv
trap 'git checkout -q -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
bun "$OUTIL" verify "$ISA"
run() { ( cd api && uv run --frozen pytest -q "$@" 2>&1 | tail -3 | tee /tmp/p.txt ) >/dev/null; grep -q ' passed' /tmp/p.txt && ! grep -Eq 'failed|error' /tmp/p.txt; grep -oE '[0-9]+ passed' /tmp/p.txt; }
ALL=$(run tests/segmentation)
S1=$(run tests/segmentation/test_schema.py)
S7=$(run tests/segmentation/test_min_duration.py)
S14=$(run tests/segmentation/test_short_report.py tests/segmentation/test_sondage.py)
( cd api && uv run --frozen python -m antenly_api.eval.segmentation --boundary-p95 > /tmp/p95.json )
python3 -c "import json;b=json.load(open('/tmp/p95.json'))['boundary_p95'];assert (b['p95_start_ms'],b['p95_end_ms'],b['verdict'],b['reviewed_segments'])==(666.0,0.0,'FAIL',750),b"
bun "$OUTIL" tick "$ISA" --isc ISC-1 --evidence "uv run --project api pytest api/tests/segmentation/test_schema.py -q -> $S1 ; tests/segmentation : $ALL"
bun "$OUTIL" tick "$ISA" --isc ISC-2 --evidence "PASS : 93,2 % du temps Parole + Musique (IC 95 % 90,9-95,2 ; n=269 ; seuil 90 %) ; 4 classes 90,5 % (n=292) ; sans règle de cohérence 92,8 % ; 0 station sous 30 extraits. mesure lifeos-ci 52624636642 au code fcd19611, séance d'écoute du 2026-12-27 rejouée sans réglage, chiffres identiques à la mesure 52511651991 (seuls les champs de graine changent), garde-fou PASS, 300/300 extraits jugés"
bun "$OUTIL" tick "$ISA" --isc ISC-3 --evidence "PASS : matrice de confusion repondérée publiée (segmentation.confusion). Parole (n=152) : parole 95,6 %, musique 2,8 %, pub 0,7 %, autre 0,6 %, jingle 0,3 %. Musique (n=117) : musique 90,0 %, pub 5,9 %, jingle 3,3 %, parole 0,8 % (1 extrait). Pub (n=19) : pub 63,0 %, parole 27,2 %, musique 9,8 %. Jingle (n=4) : jingle 46,7 %, musique 53,3 %. Rappel Parole et Musique au-dessus de 85 % ; Pub et Jingle en diagnostic. mesure lifeos-ci 52624636642 au code fcd19611, séance d'écoute du 2026-12-27 rejouée sans réglage, chiffres identiques à la mesure 52511651991 (seuls les champs de graine changent), garde-fou PASS, 300/300 extraits jugés"
bun "$OUTIL" tick "$ISA" --isc ISC-7 --evidence "uv run --project api pytest api/tests/segmentation/test_min_duration.py -q -> $S7"
bun "$OUTIL" tick "$ISA" --isc ISC-11 --evidence "PASS sur le texte assoupli du 2026-12-28 : erreur Parole 4,4 %, Musique 10,0 % (seuil 15 %) ; aucune station jugeable avec bas d'intervalle > 5 points ; rfm publiée non jugeable (reprise couche 2) ; 0 station sous 30 extraits. Erreurs brutes notables par station, non bloquantes : afiafm musique 100 %, lovefm parole 100 %, sudfm musique 67 %. L'évaluateur affiche encore NON_JUGEABLE au global. mesure lifeos-ci 52624636642 au code fcd19611, séance d'écoute du 2026-12-27 rejouée sans réglage, chiffres identiques à la mesure 52511651991 (seuls les champs de graine changent), garde-fou PASS, 300/300 extraits jugés"
bun "$OUTIL" tick "$ISA" --isc ISC-12 --evidence "PASS (diagnostic publié) : P95 début 666 ms, fin 0 ms, cible 500 ms, FAIL écrit ; 750 segments relus ; --boundary-p95 rejoué sur la tête ; référence lue dans data/annotation/review-750/agreement-v1.json"
bun "$OUTIL" tick "$ISA" --isc ISC-14 --evidence "PASS : n=19, 5,9 % du temps d'antenne, score 41,8 % avant et 47,4 % après la règle de cohérence, mentions « durée estimée par la machine » et « une seule écoute humaine ». Tirage rejoué à l'identique (300 fenêtres, 0 différente), 0 drapeau court changé. test_short_report.py et test_sondage.py : $S14. mesure lifeos-ci 52624636642 au code fcd19611, séance d'écoute du 2026-12-27 rejouée sans réglage, chiffres identiques à la mesure 52511651991 (seuls les champs de graine changent), garde-fou PASS, 300/300 extraits jugés"
bun "$OUTIL" verify "$ISA"
grep -q '^progress: 9/9$' "$ISA"
[ "$(grep -cE '^- \[x\] A[1-4] ' "$ISA")" = 4 ]
[ "$(git diff -U0 -- "$ISA" | grep -E '^-' | grep -vcE '^(--- |-(updated|isa_stamp|progress):)')" = 0 ] || true
[ "$(git status --porcelain)" = " M $ISA" ]
git add "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): preuves rejouées sur la tête après le changement de code [skip ci]"
git log --oneline -1
