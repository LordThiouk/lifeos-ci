# PR #100 (fr-04) : option A validée par Papa le 30/12/2026 — fichier de prédictions + citations de l'ISA

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `58f725fcfba1b2b68dd63803af28cb3ee5f1ebde`.
ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md` (9/9, phase build).
Tu fais seulement les étapes 1 à 3 ci-dessous, puis UN commit local. Tu ne lances aucune étape FullRun (build, verify, max), tu ne coches ni ne décoches rien, tu ne signes rien.

## Pourquoi
Le max global (lifeos-ci 52813993678) a été arrêté avant l'agent par le contrôle des preuves `opencode/verify-mech-checks.sh`. Rapport : branche antenly `fullrun-logs/fr04-max-global-52813993678-internal`, fichier `.fullrun/logs/fr04-max-global-52813993678/internal/controles.md`. Lignes exactes :
```
- Preuves : **FAIL** — 17 fichier(s), 3 absent(s), 4 SHA non ancré(s), 0 hors dépôt
  - ambigu : agreement-v1.json -> data/annotation/review-750/agreement-v1.json, data/annotation/review-v1/agreement-v1.json
  - absent : api/tests/segmentation/test_speech_music.py
  - absent : predictions-test-continu-v1.json (aucune correspondance dans l'arbre)
  - SHA non ancré : 20261102
  - SHA non ancré : 20261102
  - SHA non ancré : 20261102
  - SHA non ancré : 20261102
```
Décision de Papa : option A. Ajouter le fichier de prédictions du jeu test (sans audio), corriger les trois autres citations dans la section Decisions de l'ISA, un seul commit.

## Étape 0 — départ
- `git rev-parse HEAD` doit être `58f725fcfba1b2b68dd63803af28cb3ee5f1ebde`. Sinon arrête-toi sans commit, `{"status":"fail"}`.
- `bun lifeos/LIFEOS/TOOLS/ISATool.ts verify MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md` (si le chemin diffère, cherche ISATool.ts sous `lifeos/`). Note le résultat.
- Empreinte des critères AVANT toute modification : lis `scope_fp` des étapes dans `MEMORY/WORK/2026-11-02-fr-04-segmentation/fullrun-carry.json` (valeur actuelle attendue `c6f4ac2cb9583cf7f5be566688503a1f3de0015fb3e4731247f82cfb9925fcc4`). Si un outil de calcul de l'empreinte est disponible en lecture (`fingerprintOfIsaFile` du module carry de lifeos, variable `LIFEOS_CARRY_TS`), calcule-la aussi et note-la. Ne signe rien et n'écris pas le carry.

## Étape 1 — fichier de prédictions
Destination : `data/annotation/fr04-lots/predictions-test-continu-v1.json`.

Origine à utiliser : le fichier réellement passé en `--predictions` par la mesure lifeos-ci 52665392213 (job `analyse-sondage`, code antenly `7c2028fd`). Ce job a lu, dans le corpus privé, `sondage-2026-12-27/tirage/tirage.json`. Une copie identique, JSON seul, a été déposée sur la branche antenly `fullrun-logs/transit-tirage-52827151142` (commit `3d7fe1bcb6a181e2a53c495fad91f5cff4693271`, fichier `tirage.json`).
Le clone cible contient normalement toutes les branches. Lis-la sans réseau :
```bash
git show origin/fullrun-logs/transit-tirage-52827151142:tirage.json > /tmp/tirage.json
sha256sum /tmp/tirage.json
```
Contrôles d'identité obligatoires avant de l'utiliser :
- sha256 = `3805a5768ac9b27fbbcc2688270baaa579672e29187267eaebed1c868b9ec0f2`, taille 91607 octets ;
- ce sha256 est égal au champ `tirage_sha256` de `data/annotation/fr04-lots/manifest-test-continu-v1.json` ;
- schéma `fr04-sondage-tirage-v1`, graine 20261227, 300 fenêtres (protocole de sondage).
ATTENTION : le nom `predictions-test-continu-v1.json` a aussi servi pour l'ancien jeu de 6 passages de 5 minutes, abandonné le 27/12/2026. N'utilise aucun fichier de cet ancien jeu. Si le contenu n'est pas le tirage du sondage (300 fenêtres, empreinte ci-dessus), ne l'utilise pas.

Si cette branche est introuvable dans le clone, ou si une empreinte ne correspond pas : ne va pas chercher ailleurs, ne régénère rien si l'audio du sondage n'est pas disponible (il n'est pas dans le dépôt, et ce job n'a pas le corpus privé). Arrête-toi sans commit et écris pourquoi. La régénération unique avec le modèle livré et le code actuel, sans réglage, n'est permise que si l'audio exact du sondage est réellement présent ; dis-le alors dans le rapport.

Si les contrôles passent : copie le fichier tel quel (octet pour octet, même sha256) vers `data/annotation/fr04-lots/predictions-test-continu-v1.json`.
Le fichier ne doit contenir que des prédictions et le tirage : aucun audio, aucun secret, aucune URL ni adresse privée. Vérifie-le (pas de `http`, pas de jeton).

Puis rejoue les commandes d'ISC-2, ISC-3 et ISC-11 de la Test Strategy, avec ce fichier et `manifest-test-continu-v1.json` (depuis `api/` si le module l'exige ; la mesure appelait `python -m antenly_api.eval.segmentation` avec ces options) :
```bash
uv run python -m antenly_api.eval.segmentation --split=test --unit=airtime --protocole=sondage --manifest data/annotation/fr04-lots/manifest-test-continu-v1.json --predictions data/annotation/fr04-lots/predictions-test-continu-v1.json
uv run python -m antenly_api.eval.segmentation --per-class --unit=airtime --protocole=sondage --manifest data/annotation/fr04-lots/manifest-test-continu-v1.json --predictions data/annotation/fr04-lots/predictions-test-continu-v1.json
uv run python -m antenly_api.eval.segmentation --per-class --per-station --unit=airtime --protocole=sondage --manifest data/annotation/fr04-lots/manifest-test-continu-v1.json --predictions data/annotation/fr04-lots/predictions-test-continu-v1.json
```
Ajoute `--per-class` à la première si la sortie ne donne pas le score Parole + Musique. Chiffres attendus, identiques aux preuves de l'ISA (Verification, entrées @41930b3) :
- ISC-2 : 93,2 % du temps Parole + Musique (n=269) ;
- ISC-3 : rappel Parole 95,6 % (n=152), rappel Musique 90,0 % (n=117) ;
- ISC-11 : erreur Parole 4,4 %, erreur Musique 10,0 %.
Si un chiffre diffère, arrête-toi SANS commit (`git checkout -- .` ou retire le fichier ajouté), `{"status":"fail"}`, et donne les chiffres obtenus.

## Étape 2 — citations dans l'ISA, section Decisions seulement
Uniquement avec `bun lifeos/LIFEOS/TOOLS/ISATool.ts replace` (ou le chemin trouvé à l'étape 0). Jamais Edit, Write, sed ou autre écriture directe sur ISA.md. `replace` exige que l'ancien texte apparaisse exactement une fois : prends assez de contexte. Section Decisions = lignes ~75 à ~433. Lignes visées : 99, 130, 185, 194, 375, 379 et 427.
- Graine : aux lignes 99, 130, 185 et 194, la valeur 20261102 est entre accents graves et le contrôle la prend pour un SHA. Garde la valeur 20261102, écris-la sans accents graves, comme ailleurs dans l'ISA (exemple ligne 319 : « graine 20261102 »). Ne touche pas aux autres nombres entre accents graves.
- Ligne 427 : remplace la citation courte `agreement-v1.json` par le chemin complet `data/annotation/review-750/agreement-v1.json` (celui que lit l'outil, déjà cité en toutes lettres dans la Verification ISC-12). Garde les accents graves autour du chemin complet.
- `api/tests/segmentation/test_speech_music.py` (lignes 375 et 379) : vérifie d'abord que ce fichier n'existe pas dans l'arbre et que `scripts/corpus/tests/test_fr04_speech_music.py` existe. La ligne 379 dit « et, si intégration, ... test_speech_music.py » : confirme que cette intégration conditionnelle n'a pas eu lieu. Ensuite remplace chaque citation de ce chemin par une mention en clair, par exemple : « test d'intégration api/tests/segmentation/test_speech_music.py non construit (intégration conditionnelle non réalisée) ». Ne retire pas la citation de `scripts/corpus/tests/test_fr04_speech_music.py`.
Interdits : changer le sens d'une décision, le texte d'un critère, la Test Strategy, le code, les coches, la phase, le carry. Montre `git diff` de l'ISA et vérifie que seules ces lignes ont changé.

## Étape 3 — contrôles avant commit
1. Contrôle des preuves, le même que la porte du max global, sur toute l'ISA (pas de `--feature`), sans le modifier :
```bash
bash /opt/lifeos-ci-tools/opencode/verify-mech-checks.sh --repo . --isa MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md --base origin/main --out /tmp/controles.md --json /tmp/controles.json --allow-fail
cat /tmp/controles.md
```
Si `/opt/lifeos-ci-tools` n'existe pas, utilise la copie sous `ci/opencode/` et dis-le. La ligne « Preuves » doit être PASS : plus aucun absent, ambigu ou SHA non ancré. Sinon pas de commit.
2. `ISATool.ts verify` doit encore réussir (empreinte ISA valide).
3. Empreinte des critères APRÈS : recalcule comme à l'étape 0. Elle doit être identique à celle d'avant (scope_fp `c6f4ac2c...`). Si elle a changé, ou si tu ne peux pas la recalculer, compare au minimum, octet pour octet, les sections Goal, Test Strategy, Anti-criteria et Features, et les lignes de critères : elles doivent être inchangées. Si la porte Vera devait se refermer, arrête-toi sans commit.
4. Nettoyage : liste les fichiers de la PR #100 qui sont des fichiers de travail (prompts, comptes rendus de run, journaux) et qui pourraient être retirés avant merge. Vérifie qu'aucun fichier cité par l'ISA, ni `data/annotation/fr04-lots/predictions-test-continu-v1.json`, n'est dans cette liste. Ne supprime rien.
5. `git status --porcelain` : seuls l'ISA et le nouveau fichier de prédictions doivent être modifiés ou ajoutés.

## Commit
Si tout est bon : un seul commit local, message :
`isa(fr-04): prédictions du sondage test et citations de Decisions pour le contrôle des preuves (option A) [skip ci]`
Ne pousse pas toi-même (le workflow pousse la branche). Pas de merge, pas de push sur main, pas de force-push, pas de suppression, aucun audio, aucun secret.

## Rapport
Écris `/tmp/task_done.md`. Ligne 1 : `{"status":"pass"}` seulement si tous les contrôles sont passés ET le commit est fait ; sinon `{"status":"fail"}`.
Ensuite, en français :
- origine, taille et sha256 du fichier de prédictions (et s'il a été régénéré) ;
- chiffres recalculés d'ISC-2, 3 et 11 face aux preuves ;
- changements de l'ISA, ligne par ligne (avant / après) ;
- résultat du contrôle des preuves (rapport complet) et empreinte des critères avant / après ;
- contrôle du nettoyage et liste de nettoyage ;
- SHA du commit ;
- PROUVÉ séparé de PAS VÉRIFIÉ.
