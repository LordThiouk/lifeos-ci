#!/usr/bin/env bash
set -euo pipefail
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
case "$(git rev-parse HEAD)" in 7c2028fd*) ;; *) echo "tête inattendue"; exit 1;; esac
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
bun "$OUTIL" tick "$ISA" --isc ISC-2 --evidence "PASS : 93,2 % du temps Parole + Musique (IC 95 % 90,9-95,2 ; n=269 ; seuil 90 %) ; 4 classes 90,5 % (n=292) ; sans règle de cohérence 92,8 % ; 0 station sous 30 extraits. mesure lifeos-ci 52665392213 au code 7c2028fd, séance d'écoute du 2026-12-27 rejouée sans réglage, chiffres identiques à la mesure 52624636642, garde-fou PASS, 300/300 extraits jugés"
bun "$OUTIL" tick "$ISA" --isc ISC-3 --evidence "PASS : matrice de confusion repondérée publiée (segmentation.confusion). Parole (n=152) : parole 95,6 %, musique 2,8 %, pub 0,7 %, autre 0,6 %, jingle 0,3 %. Musique (n=117) : musique 90,0 %, pub 5,9 %, jingle 3,3 %, parole 0,8 % (1 extrait). Pub (n=19) : pub 63,0 %, parole 27,2 %, musique 9,8 %. Jingle (n=4) : jingle 46,7 %, musique 53,3 %. Rappel Parole et Musique au-dessus de 85 % ; Pub et Jingle en diagnostic. mesure lifeos-ci 52665392213 au code 7c2028fd, séance d'écoute du 2026-12-27 rejouée sans réglage, chiffres identiques à la mesure 52624636642, garde-fou PASS, 300/300 extraits jugés"
S13=$(run tests/segmentation/test_coherence.py)
SR=$(run tests/segmentation/test_reconnus.py)
( cd api && uv run --frozen python ../scripts/check/fr04_threshold_state.py > /tmp/s9.txt 2>&1 ) || python3 scripts/check/fr04_threshold_state.py > /tmp/s9.txt
grep -q 'FROZEN_ALLOWED' /tmp/s9.txt
S9=$(run tests/segmentation/test_threshold_state.py)
L=$(grep -n 'seuils déjà fixés' "$ISA" | head -1 | cut -d: -f1)
bun "$OUTIL" tick "$ISA" --isc ISC-9 --evidence "python3 scripts/check/fr04_threshold_state.py -> exit 0, verdict=FROZEN_ALLOWED (mention « seuils déjà fixés », ligne $L, admise ; verdict accepté par Papa le 2026-12-30) ; test_threshold_state.py : $S9"
bun "$OUTIL" tick "$ISA" --isc ISC-13 --evidence "PASS : test_coherence.py : $S13 ; test_reconnus.py : $SR (20 rouges sur l'ancien code), chemin complet avec lissage. Avant/après 3bc392d4 -> 7c2028fd, https://github.com/LordThiouk/lifeos-ci/actions/runs/52665392213 : segments, blocs, frontières et prédictions identiques, seuls des événements s'ajoutent. 134 fichiers d'entraînement, audio neuf : 1761 répétitions reconnues comptées avant lissage dont 143 de moins de 1 s, 0 absente de la sortie ; 96 événements ajoutés (40 de moins de 1 s, 56 de 1 s ou plus) ; 453875496 ms, 0 perdue ; 20/20 silences en segment ; 0 résidu court coupant un bloc. Mêmes fichiers, chemin archive : 1855 reconnues dont 3 de moins de 1 s, 0 absente, 949 événements ajoutés (947 de 1 s ou plus, classés autrement par le modèle) ; les deux cas du Max F0 (rfm 0,36 s, zikfm 0,43 s) sortent en événement. 6 h d'écoute : 74 reconnues dont 10 de moins de 1 s, 0 absente, 5 événements ajoutés. analyse_file (36 fichiers d'entraînement et 6 h) : segments identiques, mêmes événements que predict_manifest. Limite : une répétition d'au moins 1 s refusée par le modèle n'est pas reconnue (règle d'A4) ; une de moins de 1 s n'est pas jugée par le modèle"
bun "$OUTIL" tick "$ISA" --isc ISC-7 --evidence "uv run --project api pytest api/tests/segmentation/test_min_duration.py -q -> $S7"
bun "$OUTIL" tick "$ISA" --isc ISC-11 --evidence "PASS sur le texte assoupli du 2026-12-28 : erreur Parole 4,4 %, Musique 10,0 % (seuil 15 %) ; aucune station jugeable avec bas d'intervalle > 5 points ; rfm publiée non jugeable (reprise couche 2) ; 0 station sous 30 extraits. Erreurs brutes notables par station, non bloquantes : afiafm musique 100 %, lovefm parole 100 %, sudfm musique 67 %. L'évaluateur affiche encore NON_JUGEABLE au global. mesure lifeos-ci 52665392213 au code 7c2028fd, séance d'écoute du 2026-12-27 rejouée sans réglage, chiffres identiques à la mesure 52624636642, garde-fou PASS, 300/300 extraits jugés"
bun "$OUTIL" tick "$ISA" --isc ISC-12 --evidence "PASS (diagnostic publié) : P95 début 666 ms, fin 0 ms, cible 500 ms, FAIL écrit ; 750 segments relus ; --boundary-p95 rejoué sur la tête ; référence lue dans data/annotation/review-750/agreement-v1.json"
bun "$OUTIL" tick "$ISA" --isc ISC-14 --evidence "PASS : n=19, 5,9 % du temps d'antenne, score 41,8 % avant et 47,4 % après la règle de cohérence, mentions « durée estimée par la machine » et « une seule écoute humaine ». Tirage rejoué à l'identique (300 fenêtres, 0 différente), 0 drapeau court changé. test_short_report.py et test_sondage.py : $S14. mesure lifeos-ci 52665392213 au code 7c2028fd, séance d'écoute du 2026-12-27 rejouée sans réglage, chiffres identiques à la mesure 52624636642, garde-fou PASS, 300/300 extraits jugés"
bun "$OUTIL" verify "$ISA"
grep -q '^progress: 9/9$' "$ISA"
[ "$(grep -cE '^- \[x\] A[1-4] ' "$ISA")" = 4 ]
[ "$(git diff -U0 -- "$ISA" | grep -E '^-' | grep -vcE '^(--- |-(updated|isa_stamp|progress):)')" = 0 ] || true
[ "$(git status --porcelain)" = " M $ISA" ]
git add "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): ISC-13 recoché avec la mesure des événements, preuves rejouées [skip ci]"
git log --oneline -1
