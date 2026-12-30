#!/usr/bin/env bash
set -euo pipefail
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
case "$(git rev-parse HEAD)" in 41930b39*) ;; *) echo "tête inattendue"; exit 1;; esac
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
command -v uv >/dev/null || pip install -q uv || pip install -q --break-system-packages uv
trap 'git checkout -q -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
bun "$OUTIL" verify "$ISA"
git diff --quiet fcd19611 HEAD -- . ':(exclude)api/tests' ':(exclude)MEMORY'
run() { ( cd api && uv run --frozen pytest -q "$@" 2>&1 | tail -3 | tee /tmp/p.txt ) >/dev/null; grep -q ' passed' /tmp/p.txt && ! grep -Eq 'failed|error' /tmp/p.txt; grep -oE '[0-9]+ passed' /tmp/p.txt; }
ALL=$(run tests/segmentation)
S1=$(run tests/segmentation/test_schema.py)
S7=$(run tests/segmentation/test_min_duration.py)
S13=$(run tests/segmentation/test_coherence.py)
S14=$(run tests/segmentation/test_short_report.py tests/segmentation/test_sondage.py)
( cd api && uv run --frozen python -m antenly_api.eval.segmentation --boundary-p95 > /tmp/p95.json )
python3 -c "import json;b=json.load(open('/tmp/p95.json'))['boundary_p95'];assert (b['p95_start_ms'],b['p95_end_ms'],b['verdict'],b['reviewed_segments'])==(666.0,0.0,'FAIL',750),b"

python3 - "$ISA" <<'PY'
import os, subprocess, sys
isa = sys.argv[1]
lignes = open(isa, encoding="utf-8").read().split("\n")
def une(debut):
    r = [l for l in lignes if l.startswith(debut)]
    assert len(r) == 1, (debut, len(r))
    return r[0]
def change(s, ancien, neuf):
    assert s.count(ancien) == 1, ancien[:40]
    return s.replace(ancien, neuf)
CHECK = ("un bout court de l'autre classe, et une répétition reconnue comme pub ou jingle ; puis passage sur les fichiers d'entraînement",
         "un bout court de l'autre classe, une pub et un jingle selon le modèle, une répétition que le modèle classe autrement et un reste de découpe de moins de 1 s, tous passés par le chemin réel (lissage, plancher de 1 s, modèle, blocs) ; puis passage sur les fichiers d'entraînement")
SEUIL = ("une répétition reconnue comme pub ou jingle n'est jamais absorbée ; 100 % des passages absorbés d'au moins 1 s présents dans les événements",
         "0 segment pub ou jingle du modèle (classe finale, après lissage et plancher) absorbé ou changé par les blocs ; une répétition classée autrement par le modèle et un reste de découpe de moins de 1 s ne sont pas des pubs ni des jingles reconnus et ne créent à eux seuls ni segment ni événement ; 100 % des passages d'au moins 1 s absorbés par la règle de blocs présents dans les événements")
TOOL = ("test_coherence.py (à construire)", "test_coherence.py")
SRC = ("décision Papa 2026-12-27", "décision Papa 2026-12-27 et 2026-12-30")
for debut, titre in (("| ISC-13 |", False), ("- [ ] **ISC-13**", True)):
    old = une(debut)
    new = old
    for a, b in (CHECK, SEUIL, TOOL, SRC):
        new = change(new, a, b)
    if titre:
        new = change(new, "et rien n'est perdu.", "et aucun temps d'antenne n'est perdu.")
    subprocess.run(["bun", os.environ["OUTIL"], "replace", isa, "--old", old, "--new", new], check=True)
PY

bun "$OUTIL" append "$ISA" --section Decisions --text "- 2026-12-30 (Papa, Dakar) : après deux écoutes défavorables, seuls les pubs et jingles reconnus par le modèle sont gardés ; l'option A (\`7c2028fd\`) est annulée par \`212f2b06\` et le texte d'ISC-13 est remplacé. Écoute 1, sur 12 événements ajoutés par l'option A : 1 à 3 extraits nettement justes. Écoute 2, option C, abandonnée : sur 15 extraits de 1 s ou plus, 6 jingle ou habillage et 9 fausses alertes ; sur 10 de moins de 1 s, 9 musique. Coût accepté : quelques vrais jingles perdus. Lissage : aucun passage pub ou jingle d'au moins 1 s avalé au lissage (0 sur 5972 en audio neuf, 0 sur 1640 en archive). Mesure avant/après sur 134 fichiers d'entraînement : https://github.com/LordThiouk/lifeos-ci/actions/runs/52719917677"
bun "$OUTIL" append "$ISA" --section Decisions --text "- 2026-12-30 (Papa, Dakar) : cas limite accepté, sans changement de code. Fichiers d'entraînement en audio neuf : 1 sur 1 120 passages acceptés à la première lecture. Un passage de 23,5 s, étiqueté pub en brut, est lu jingle ; le second lissage avance sa fin de 0,5 s et, sur ces 23 s, le modèle relit musique. Ni pub ni jingle à la sortie à cet endroit, temps d'antenne conservé ; le cas existait avant le retrait de l'option A. Règle retenue pour ISC-13 : seule compte la classe finale du modèle, après le dernier lissage et le plancher de 1 s, même si une lecture intermédiaire disait pub ou jingle. Le passage n'a pas été écouté. Runs : https://github.com/LordThiouk/lifeos-ci/actions/runs/52719917677 (compte) et https://github.com/LordThiouk/lifeos-ci/actions/runs/52759849348 (diagnostic)"

( cd api && uv run --frozen python ../scripts/check/fr04_threshold_state.py > /tmp/s9.txt 2>&1 ) || python3 scripts/check/fr04_threshold_state.py > /tmp/s9.txt
grep -q 'FROZEN_ALLOWED' /tmp/s9.txt
S9=$(run tests/segmentation/test_threshold_state.py)
L=$(grep -n 'seuils déjà fixés' "$ISA" | head -1 | cut -d: -f1)
M="mesure lifeos-ci 52665392213 au code 7c2028fd, séance d'écoute du 2026-12-27 rejouée sans réglage, chiffres identiques à la mesure 52624636642, garde-fou PASS, 300/300 extraits jugés ; segments, blocs, frontières et prédictions identiques au code 41930b39 (mesure 52719917677)"
tick() { bun "$OUTIL" tick "$ISA" --isc "$1" --evidence "$2"; }
tick ISC-1 "uv run --project api pytest api/tests/segmentation/test_schema.py -q -> $S1 ; tests/segmentation : $ALL"
tick ISC-2 "PASS : 93,2 % du temps Parole + Musique (IC 95 % 90,9-95,2 ; n=269 ; seuil 90 %) ; 4 classes 90,5 % (n=292) ; sans règle de cohérence 92,8 % ; 0 station sous 30 extraits. $M"
tick ISC-3 "PASS : matrice de confusion repondérée publiée (segmentation.confusion). Parole (n=152) : parole 95,6 %, musique 2,8 %, pub 0,7 %, autre 0,6 %, jingle 0,3 %. Musique (n=117) : musique 90,0 %, pub 5,9 %, jingle 3,3 %, parole 0,8 % (1 extrait). Pub (n=19) : pub 63,0 %, parole 27,2 %, musique 9,8 %. Jingle (n=4) : jingle 46,7 %, musique 53,3 %. Rappel Parole et Musique au-dessus de 85 % ; Pub et Jingle en diagnostic. $M"
tick ISC-7 "uv run --project api pytest api/tests/segmentation/test_min_duration.py -q -> $S7"
tick ISC-9 "python3 scripts/check/fr04_threshold_state.py -> exit 0, verdict=FROZEN_ALLOWED (mention « seuils déjà fixés », ligne $L, admise ; verdict accepté par Papa le 2026-12-30) ; test_threshold_state.py : $S9"
tick ISC-11 "PASS sur le texte assoupli du 2026-12-28 : erreur Parole 4,4 %, Musique 10,0 % (seuil 15 %) ; aucune station jugeable avec bas d'intervalle > 5 points ; rfm publiée non jugeable (reprise couche 2) ; 0 station sous 30 extraits. Erreurs brutes notables par station, non bloquantes : afiafm musique 100 %, lovefm parole 100 %, sudfm musique 67 %. L'évaluateur affiche encore NON_JUGEABLE au global. $M"
tick ISC-12 "PASS (diagnostic publié) : P95 début 666 ms, fin 0 ms, cible 500 ms, FAIL écrit ; 750 segments relus ; --boundary-p95 rejoué sur la tête ; référence lue dans data/annotation/review-750/agreement-v1.json"
tick ISC-13 "PASS : test_coherence.py : $S13 (pub et jingle du modèle, répétition classée autrement, reste de découpe, par le chemin réel). 134 fichiers d'entraînement, mesure https://github.com/LordThiouk/lifeos-ci/actions/runs/52719917677, avant/après 7de29da3 -> 41930b39 : segments, blocs, frontières et classes identiques, plus aucun événement répétition reconnue. Audio neuf : 96 événements retirés (1369 -> 1273), 453875496 ms, 0 perdue, 5160 blocs, 20/20 silences de 10 s en segment, 0 résidu court coupant un bloc, 2257 passages pub ou jingle dont 0 absorbé par les blocs, 0 sur 5972 avalé au lissage. Archive : 949 retirés (2188 -> 1239), 0 ms perdue, 23/23 silences, 1712 passages dont 0 absorbé. Cas limite accepté : 1 sur 1 120 (voir Decisions du 2026-12-30)"
tick ISC-14 "PASS : n=19, 5,9 % du temps d'antenne, score 41,8 % avant et 47,4 % après la règle de cohérence, mentions « durée estimée par la machine » et « une seule écoute humaine ». Tirage rejoué à l'identique (300 fenêtres, 0 différente), 0 drapeau court changé. test_short_report.py et test_sondage.py : $S14. $M"
bun "$OUTIL" verify "$ISA"
grep -q '^progress: 9/9$' "$ISA"
[ "$(grep -cE '^- \[x\] A[1-4] ' "$ISA")" = 4 ]
[ "$(git status --porcelain)" = " M $ISA" ]
git add "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): texte d'ISC-13 validé, cas limite accepté, ISC-13 recoché [skip ci]"
git log --oneline -1
