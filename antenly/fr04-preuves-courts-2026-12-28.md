# FR-04 : rejouer les preuves après le correctif sondage et re-cocher (demande de Papa, 2026-12-28)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `ec14b5c3`.
Une seule action : exécuter **tel quel** le script ci-dessous, une fois, depuis la racine du dépôt antenly. Rien d'autre.

Interdits : modifier un autre fichier que cette ISA, l'éditer autrement que par ce script, cocher une autre ISC, écrire le
carry ou une signature, modifier du code, réécrire l'historique, pousser, merger, lire le split test, afficher un secret.
Si le script s'arrête, ne le corrige pas : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.
S'il réussit, écris `{"status":"success"}` puis sa sortie.

```bash
bash <<'SCRIPT'
set -euo pipefail
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
case "$(git rev-parse HEAD)" in ec14b5c3*) ;; *) echo "tête inattendue"; exit 1;; esac
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
command -v uv >/dev/null || pip install -q uv || pip install -q --break-system-packages uv
trap 'git checkout -q -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
bun "$OUTIL" verify "$ISA"
run() { ( cd api && uv run --frozen pytest -q "$@" 2>&1 | tail -3 | tee /tmp/p.txt ) >/dev/null; grep -q ' passed' /tmp/p.txt && ! grep -Eq 'failed|error' /tmp/p.txt; grep -oE '[0-9]+ passed' /tmp/p.txt; }
ALL=$(run tests/segmentation)
S1=$(run tests/segmentation/test_schema.py)
S7=$(run tests/segmentation/test_min_duration.py)
S13=$(run tests/segmentation/test_coherence.py)
S14=$(run tests/segmentation/test_short_report.py tests/segmentation/test_sondage.py)
python3 scripts/check/fr04_threshold_state.py > /tmp/t9.txt
grep -q 'OK' /tmp/t9.txt
( cd api && uv run --frozen python -m antenly_api.eval.segmentation --boundary-p95 > /tmp/p95.json )
python3 -c "import json;b=json.load(open('/tmp/p95.json'))['boundary_p95'];assert (b['p95_start_ms'],b['p95_end_ms'],b['verdict'],b['reviewed_segments'])==(666.0,0.0,'FAIL',750),b"
M="mesure lifeos-ci 52301174291, job analyse-sondage (code 0f324092), séance d'écoute du 2026-12-27 rejouée sans réglage, garde-fou PASS, 300/300 extraits jugés"
tick() { bun "$OUTIL" tick "$ISA" --isc "$1" --evidence "$2"; }
tick ISC-1 "uv run --project api pytest api/tests/segmentation/test_schema.py -q -> $S1 ; tests/segmentation : $ALL"
tick ISC-7 "uv run --project api pytest api/tests/segmentation/test_min_duration.py -q -> $S7"
tick ISC-9 "python3 scripts/check/fr04_threshold_state.py -> exit 0, frozen_claims=[], verdict=OK"
tick ISC-2 "PASS : 93,2 % du temps Parole + Musique (IC 95 % 90,9-95,2 ; n=269 ; seuil 90 %) ; 4 classes 90,5 % (n=292) ; sans règle de cohérence 92,8 % ; 0 station sous 30 extraits. $M"
tick ISC-3 "PASS : rappel Parole 95,6 % (n=152), Musique 90,0 % (n=117), seuil 85 % ; diagnostic Pub 63,0 % (n=19), Jingle 46,7 % (n=4). $M"
tick ISC-11 "PASS sur le texte assoupli du 2026-12-28 : erreur Parole 4,4 %, Musique 10,0 % (seuil 15 %) ; aucune station jugeable avec bas d'intervalle > 5 points ; rfm publiée non jugeable (reprise couche 2) ; 0 station sous 30 extraits. Erreurs brutes notables par station, non bloquantes : afiafm musique 100 %, lovefm parole 100 %, sudfm musique 67 %. L'évaluateur affiche encore NON_JUGEABLE au global. $M"
tick ISC-12 "PASS (diagnostic publié) : P95 début 666 ms, fin 0 ms, cible 500 ms, FAIL écrit ; 750 segments relus ; --boundary-p95 rejoué sur la tête"
tick ISC-13 "PASS : test_coherence.py $S13 ; 134 fichiers d'entraînement (seuil résiduel 9,5 s, absorption 0 s) : 0 résidu court coupant un bloc, 68/68 résidus de 10 s ou plus en segment, 20/20 silences de 10 s ou plus en segment silence, 1273 événements, aucun bout Parole ou Musique absorbé (seuil 0 s), 0 pub ou jingle absorbé, 453875496 ms en entrée et en sortie, 0 panne ; la présence des passages absorbés dans les événements est prouvée par les tests, sans compte séparé sur les fichiers d'entraînement. mesure lifeos-ci 52236324930, job preuves-train (code 8d90b669 ; segmentation inchangée depuis)"
tick ISC-14 "PASS : n=19, 5,9 % du temps d'antenne, score 41,8 % avant et 47,4 % après la règle de cohérence, mentions « durée estimée par la machine » et « une seule écoute humaine ». Double comptage corrigé (0f324092) : tirage rejoué à l'identique (300 fenêtres, 0 différente), 0 drapeau court changé, chiffres inchangés. test_short_report.py et test_sondage.py : $S14. $M"
bun "$OUTIL" verify "$ISA"
grep -q '^progress: 9/9$' "$ISA"
git add "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): preuves rejouées après le correctif des passages courts [skip ci]"
git log --oneline -1
SCRIPT
```
