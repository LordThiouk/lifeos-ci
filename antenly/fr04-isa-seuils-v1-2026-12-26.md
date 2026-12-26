# ISA fr-04 : seuils v1 validés par Papa le 2026-12-26

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `79cbaac7d445c6138ec1fa6ccf512caa5f6a90f5`.
Une seule action : exécuter **tel quel** le script ci-dessous, une fois, depuis la racine du dépôt antenly. Rien d'autre.

Interdits : cocher ou décocher une ISC, modifier un autre fichier, éditer l'ISA autrement que par ces commandes, lancer un
build, un test, une mesure ou une revue, écrire le carry, réécrire l'historique (`reset`, `amend`, `rebase`), pousser, merger,
afficher un secret. Si le script s'arrête, ne le corrige pas : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`.

```bash
bash <<'SCRIPT'
export OUTIL="$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)"
[ "$(git rev-parse HEAD)" = 79cbaac7d445c6138ec1fa6ccf512caa5f6a90f5 ] || { echo "tête inattendue"; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
trap 'git checkout -- MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md; echo "ÉCHEC, ISA restaurée"' ERR
set -euo pipefail
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
T="bun $OUTIL"
AVANT=$(grep -E '^- \[[ x]\] \*\*ISC-(1|4|6|7|8|9|10|12)\*\*' "$ISA" | sha256sum)
$T verify "$ISA"
$T replace "$ISA" --old 'La classification atteint 90 % sur le corpus 24 h tenu à l'"'"'écart. · type: metric · check: évaluation sur le split de test gelé du corpus · threshold: 90 % minimum, PROVISOIRE non figé avant clôture de l'"'"'ISA corpus · tool: uv run python -m antenly_api.eval.segmentation --split=test · anchors_to: literal' --new 'La classification atteint 85 % d'"'"'exactitude sur Parole + Musique, sur le corpus 24 h tenu à l'"'"'écart ; le score sur les quatre classes est publié à côté, en transparence. · type: metric · check: évaluation sur le split de test gelé du corpus, segments annotés parole ou musique ; score 4 classes publié en plus · threshold: 85 % minimum sur Parole + Musique en v1 ; score 4 classes publié, non bloquant · tool: uv run python -m antenly_api.eval.segmentation --split=test · anchors_to: derived: décision Papa 2026-12-26 (PRD : 90 %)'
$T replace "$ISA" --old 'Chaque classe atteint 85 % de rappel sur le corpus de test. · type: metric · check: matrice de confusion par classe · threshold: rappel 85 % minimum pour chacune des 4 classes · tool' --new 'Parole et Musique atteignent chacune 85 % de rappel sur le corpus de test ; Pub et Jingle sont suivis en diagnostic en v1, leur cible de 85 % est reportée en phase 2. · type: metric · check: matrice de confusion par classe · threshold: rappel 85 % minimum pour Parole et pour Musique ; rappels de Pub et de Jingle publiés, non bloquants en v1 · tool'
$T replace "$ISA" --old 'atteignent 0,85 de F1 à 2 s près.' --new 'atteignent 0,80 de F1 à 2 s près.'
$T replace "$ISA" --old 'ne comptent pas · threshold: F1 0,85 minimum à 2 s' --new 'ne comptent pas · threshold: F1 0,80 minimum à 2 s en v1'
$T replace "$ISA" --old 'Le segmenteur commet au plus 10 % d'"'"'erreur de classe par classe et au plus 5 points d'"'"'écart entre stations, mesurés sur' --new 'Sur Parole et Musique, le segmenteur commet au plus 15 % d'"'"'erreur de classe par classe et au plus 5 points d'"'"'écart entre stations (cible de 10 % et classes Pub et Jingle : phase 2), mesurés sur'
$T replace "$ISA" --old 'threshold: ≤ 10 % d'"'"'erreur par classe, ≤ 5 points d'"'"'écart entre stations (décision Papa 2026-11-21 03:09 ;' --new 'threshold: ≤ 15 % d'"'"'erreur pour Parole et pour Musique en v1 (cible ≤ 10 % en phase 2), ≤ 5 points d'"'"'écart entre stations sur ces deux classes (décisions Papa 2026-11-21 03:09 et 2026-12-26 ;'
$T replace "$ISA" --old '- Seuil de 90 % provisoire, non figé' --new '- Seuil d'"'"'ISC-2 en v1 : 85 % sur Parole + Musique, score 4 classes publié (décision Papa 2026-12-26 ; le PRD demande 90 %)'
$T replace "$ISA" --old '| 90 % minimum, PROVISOIRE non figé avant clôture de l'"'"'ISA corpus | uv run python -m antenly_api.eval.segmentation --split=test | literal |' --new '| 85 % minimum sur Parole + Musique en v1 ; score 4 classes publié, non bloquant | uv run python -m antenly_api.eval.segmentation --split=test | derived: décision Papa 2026-12-26 (PRD : 90 %) |'
$T replace "$ISA" --old '| rappel 85 % minimum pour chacune des 4 classes |' --new '| rappel 85 % minimum pour Parole et pour Musique ; Pub et Jingle publiés, non bloquants en v1 |'
$T replace "$ISA" --old 'ne comptent pas | F1 0,85 minimum à 2 s |' --new 'ne comptent pas | F1 0,80 minimum à 2 s en v1 |'
$T replace "$ISA" --old '| ≤ 10 % d'"'"'erreur par classe, ≤ 5 points d'"'"'écart entre stations ; aucun segment du test dans l'"'"'entraînement, graine du split écrite |' --new '| ≤ 15 % d'"'"'erreur pour Parole et pour Musique en v1, ≤ 5 points d'"'"'écart entre stations sur ces deux classes (cible ≤ 10 % et classes Pub et Jingle : phase 2) ; aucun segment du test dans l'"'"'entraînement, graine du split écrite |'
$T replace "$ISA" --old '--split=test — 90 % minimum, PROVISOIRE' --new '--split=test — 85 % minimum sur Parole + Musique, score 4 classes publié'
$T replace "$ISA" --old '--per-class — rappel 85 % minimum par classe' --new '--per-class — rappel 85 % minimum pour Parole et pour Musique ; Pub et Jingle en diagnostic'
$T replace "$ISA" --old '— F1 0,85 minimum sur les vrais changements de classe' --new '— F1 0,80 minimum sur les vrais changements de classe'
$T replace "$ISA" --old '| ISC-2 | ≥ 90 % exactitude sur split test |' --new '| ISC-2 | ≥ 85 % exactitude Parole + Musique sur split test (≥ 90 % sur 4 classes avant le 2026-12-26) |'
$T replace "$ISA" --old '| ISC-3 | rappel ≥ 85 % pour chacune des 4 classes |' --new '| ISC-3 | rappel ≥ 85 % pour Parole et pour Musique (4 classes avant le 2026-12-26) |'
$T replace "$ISA" --old '| ISC-5 | F1 0,85 à ±2 s |' --new '| ISC-5 | F1 0,80 à ±2 s (0,85 avant le 2026-12-26) |'
$T replace "$ISA" --old '| ISC-11 | ≤ 10 % erreur par classe, ≤ 5 points d'"'"'écart stations, avec IC, test jamais vu |' --new '| ISC-11 | ≤ 15 % erreur pour Parole et pour Musique, ≤ 5 points d'"'"'écart stations, avec IC, test jamais vu (≤ 10 % sur toutes les classes avant le 2026-12-26) |'
$T append "$ISA" --section "Decisions" --text '- 2026-12-26 (décision Papa) : seuils ajustés pour la v1. ISC-2 : au moins 85 % sur Parole + Musique (90 % provisoire auparavant), score 4 classes publié en transparence. ISC-3 : 85 % gardés pour Parole et pour Musique ; Pub et Jingle en suivi diagnostique, leur cible de 85 % passe en phase 2 avec le catalogue d'"'"'empreintes `ad`/`jingle` et 7 jours d'"'"'antenne en production. ISC-5 : F1 d'"'"'au moins 0,80 à 2 s (0,85 auparavant). ISC-6 : phase 2 confirmée (piste texte abandonnée le 2026-12-23, report du 2026-12-25), texte inchangé. ISC-11 : en v1, au plus 15 % d'"'"'erreur pour Parole et pour Musique (10 % auparavant), en cohérence avec les 85 % d'"'"'ISC-3 ; écart entre stations inchangé (5 points) ; la cible de 10 % et les classes Pub et Jingle passent en phase 2, car une borne de 10 % n'"'"'est pas démontrable avec 20 jingles. Cette décision prime sur les seuils antérieurs cités dans cette ISA. ISC-1, ISC-4, ISC-7, ISC-8, ISC-9, ISC-10 et ISC-12 sont inchangés ; aucune coche. Mesure connue de Papa à cette date, sur train en validation croisée (lifeos-ci 51906137168, archive / audio neuf) : Parole + Musique 86,5 % / 85,9 %, 4 classes 83,6 % / 82,6 %, Parole 86,0 % / 85,2 %, Musique 87,1 % / 86,7 %, Pub 13/18 et 12/18, Jingle 11/27 et 10/27, F1 des frontières 0,94 / 0,80 sur 8 transitions. Le split test n'"'"'a pas été lu.'
$T verify "$ISA"
[ "$(git diff --name-only)" = "$ISA" ]
[ "$(grep -E '^- \[[ x]\] \*\*ISC-(1|4|6|7|8|9|10|12)\*\*' "$ISA" | sha256sum)" = "$AVANT" ]
[ "$(grep -cE '^- \[x\] \*\*ISC' "$ISA")" = 3 ]
[ "$(grep -cE '^- \[ \] \*\*ISC-(2|3|5|11)\*\*' "$ISA")" = 4 ]
grep -q '^progress: 3/12$' "$ISA"
grep -q '^phase: build$' "$ISA"
python3 scripts/check/fr04_threshold_state.py >/dev/null
trap - ERR
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): seuils v1 d'ISC-2, ISC-3, ISC-5 et ISC-11 (décision Papa du 2026-12-26)"
git show --stat HEAD | tail -3
SCRIPT
```

Écris ensuite `/tmp/task_done.md` : première ligne `{"status":"pass"}`, puis la sortie brute du script. Arrête-toi là.
