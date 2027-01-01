# Correctif générique du pipeline lifeos-ci (5 défauts prouvés)

## Contexte
Dépôt : LordThiouk/lifeos-ci, branche `fix/pipe-correctifs-2027-01-01` (partie de `feat/ffmpeg-version-produit`, commit 12ff946). Les runs produit en cours utilisent `feat/ffmpeg-version-produit` : ne touche QUE cette branche-ci. Les correctifs doivent être **génériques** (valables pour tout dépôt produit), sans rien de spécifique à antenly. Défauts observés le 31/12/2026 sur les PR antenly #105 et #109.

## Défauts à corriger
1. **Signature de l'étape 1 qui échoue à tort** : `opencode/sign-completeness-pre.mjs` (boucle autour des lignes 93 à 105) recopie toutes les étapes précédentes du carry, y compris l'étape 4 (build). Quand les preuves du build sont périmées, `exportCarry` (FullRunCarry.ts, vers la ligne 526) refuse et le message dit à tort « clé d'empreinte ISA absente ». Correctif : ne recopier que les étapes 1 à 3, exactement comme `opencode/sign-vera-carry.mjs` (lignes 104 à 111). Si possible, rendre aussi le message d'erreur exact (preuves de build périmées, pas clé absente).
2. **`task.yml` ne transmet pas `silence_seconds`** : `_agent-run.yml` accepte `silence_seconds` (30 à 3600) mais `task.yml` ne l'expose pas. Ajoute l'entrée optionnelle (vide = valeur par défaut actuelle) et passe-la à `_agent-run.yml`.
3. **Chien de garde qui coupe un agent dont un test tourne encore** : après 360 s sans écriture dans le log opencode, le modèle est coupé même si une commande enfant (par exemple un test de 20 min) est toujours active. Correctif : tant qu'un processus descendant de la session opencode est actif (hors opencode lui-même et hors processus en sommeil infini), considérer l'agent comme vivant, avec un plafond dur qui reste le timeout global du job. Regarde `opencode/silence-watch.sh`, `opencode/run-fullrun.sh` (fonction de surveillance vers les lignes 542 à 620), `opencode/subagent-watch.sh`.
4. **Plafond de 15 min des tests bruts dans verify** : `opencode/verify-mech-checks.sh` ligne 113 (`timeout 900`) et `opencode/verify-raw-tests.sh` (`--timeout-min`) coupent chaque commande de test à 15 min (code 124), ce qui bloque des features dont les tests durent environ 20 min. Correctif : rendre ce plafond réglable (entrée de workflow `raw_test_timeout_minutes`, défaut 45, borné par le timeout du job) et le brancher dans les workflows verify (`fr-verify-parallel.yml`, `isa-pipeline.yml` et ceux qui appellent ces scripts). Un test coupé doit rester un BLOCK clair (« test coupé au plafond de N min »), jamais un PASS.
5. **Faux quota « 429 »** : `opencode/quota.sh` (ligne 64, regex `(^|[^0-9])429([^0-9]|$)`) et `opencode/run-fullrun.sh` (ligne 693, `\b429\b`) prennent un « 429 » quelconque (horodatage, durée, numéro) pour une limite d'usage. Correctif : n'accepter que les vraies formes d'erreur d'API, comme le fait déjà `opencode/progress.sh` ligne 86 (status_code 429, « too many requests », « rate limit exceeded », « free usage limit reached »…).

## Règles
- Interdit de toucher `models.txt` et la liste des modèles.
- Aucun secret affiché ni écrit. Aucun push sur main, aucun merge, pas de force-push.
- Pour chaque défaut, ajoute ou adapte un test dans `opencode/tests/` qui échoue avant le correctif et passe après. Lance toute la suite concernée et colle la sortie brute (dernières lignes avec le nombre de tests OK/KO).
- Petits commits clairs, un par défaut, poussés sur `fix/pipe-correctifs-2027-01-01`.
- Ne supprime pas ce fichier prompt (il sera supprimé avant le merge).

## Rapport attendu
Pour chaque défaut : fichiers modifiés, sha du commit, test ajouté, sortie brute du test. Puis la liste de ce qui n'a pas pu être corrigé et pourquoi.
