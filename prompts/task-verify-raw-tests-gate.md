# Tâche lifeos-ci — portes « sortie brute des tests » + « empreinte vide » en verify (générique)

Dépôt cible : LordThiouk/lifeos-ci (cette branche). Tu modifies UNIQUEMENT ce dépôt.
Correctif GÉNÉRIQUE : aucun nom de produit, aucun chemin métier, aucun ID d'ISC/feature en dur.

## Contexte (faits établis)

- En verify (`inputs.read_only_target` et `CHAIN_PHASE=verify`), le verdict d'une cellule vient
  uniquement de la 1re ligne de `task_done.md` écrite par le modèle
  (`.github/workflows/_agent-run.yml`, étape « Enregistrer le verdict dans le cache (verify) »,
  `verify-verdict.sh from-task-done` puis `verify-verdict.sh put`).
- La sortie d'opencode est redirigée dans un fichier (`tee -a "$live_log" > "$log"`) et n'est
  affichée dans le log du job que si `status=erreur`. Résultat : un verify peut être PASS sans
  aucune sortie brute de tests dans le log du job.
- `opencode/isa-features.sh hash` renvoie le SHA-256 du contenu vide
  (`e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`) quand aucun fichier ni
  aucun état d'ISC n'est trouvé pour la feature ; ce verdict est quand même enregistré PASS.

## À faire (ajouts fail-closed uniquement)

### 1. Nouveau script `opencode/verify-raw-tests.sh`

Sous-commandes :

- `extract-cmds --prompt <fichier>` : affiche, une par ligne, les commandes déclarées dans le prompt
  assemblé par des lignes exactement de la forme `verify-test-cmd: <commande>` (préfixe en début de
  ligne, espaces de tête tolérés). Aucune commande = sortie vide, code 0.
- `run --prompt <fichier> --dir <dépôt cible> --out <log> [--timeout-min N]` : exécute chaque
  commande déclarée avec `bash -c` dans `--dir`, environnement minimal (`env -i` avec PATH, HOME,
  TMPDIR, LANG ; AUCUN jeton ni secret), `timeout` borné ; la sortie complète (stdout+stderr) est
  écrite dans `--out` ET sur stdout (donc visible dans le log du job), précédée d'une ligne
  `### verify-test-cmd: <commande>` et suivie de `### rc=<code>`. Code de sortie = 1 si une
  commande a rc≠0, sinon 0. Aucune commande déclarée : écrit `### aucune commande déclarée` et code 0.
- `gate --log <fichier> [--patterns <fichier>]` : affiche `PASS` (code 0) ou `BLOCK <raison>`
  (code 1). BLOCK si le fichier est absent/vide, si une ligne `### rc=` est ≠0, si aucune signature
  de succès n'est trouvée, ou si une signature d'échec est trouvée.
  Signatures dans un fichier extensible `opencode/raw-test-patterns.txt` (format : `ok<TAB>regex`
  ou `fail<TAB>regex`, une par ligne, `#` = commentaire). Prévoir AU MINIMUM :
  - pytest : début `test session starts` ET résumé `=+ .*[0-9]+ passed` (les deux exigés) ;
    échec : `[0-9]+ failed`, `[0-9]+ error`.
  - flutter test : `All tests passed!` ; échec `Some tests failed`.
  - phpunit / artisan : `OK \([0-9]+ tests?` ou `Tests: +[0-9]+ passed` ; échec `FAILURES!`.
  - bun test / jest / vitest : `[0-9]+ pass` / `Tests: +[0-9]+ passed` ; échec `[1-9][0-9]* fail`.
  Une signature « ok » d'un outil n'est valide que si toutes les regex « ok » de CE outil sont présentes
  (format conseillé : `ok<TAB><outil><TAB>regex`). Documente le format en tête du fichier.
- `empty-hash <hash>` : code 1 et `BLOCK empreinte de feature vide (aucun fichier ni ISC trouvé)`
  si le hash vaut le SHA-256 du contenu vide (calcule-le avec `printf '' | sha256sum`, pas en dur
  seulement), sinon `PASS` code 0.

Copier ce script et `raw-test-patterns.txt` dans les outils figés root comme les autres
(étape « Outils de confiance figés » : même mécanisme que `verify-status-gate.sh`), et les appeler
via `$TOOLS_DIR/opencode/...` (jamais depuis la copie modifiable par l'agent).

### 2. `.github/workflows/_agent-run.yml` (verify seulement)

Uniquement si `inputs.read_only_target` ET `CHAIN_PHASE` = `verify` (ne rien changer pour build,
vera, max, task) :

a) Nouvelle étape « Tests bruts (verify, mécanique) » APRÈS « Exécuter opencode » et AVANT
   « Enregistrer le verdict dans le cache (verify) », `if: always() && !cancelled()` + condition verify :
   lance `verify-raw-tests.sh run --prompt "$RUNNER_TEMP/oc/prompt.md" --dir target --out "$RUNNER_TEMP/oc/raw-tests.log"`
   (ne pas faire échouer l'étape sur rc≠0 : `|| true`, la porte décide).
   Si AUCUNE commande n'est déclarée : copier dans `raw-tests.log` la version masquée du journal
   opencode (`redact-log.sh`, déjà utilisé) et l'afficher dans un `::group::` « Sortie opencode
   (masquée) » pour que la sortie brute éventuelle apparaisse dans le log du job.
b) Nouvelle étape « Porte sortie brute des tests (verify) » : `verify-raw-tests.sh gate --log ... `,
   résultat écrit dans `$GITHUB_STEP_SUMMARY` et dans un fichier `$RUNNER_TEMP/oc/raw-gate.txt`.
   BLOCK ⇒ l'étape échoue (exit 1).
c) Dans « Enregistrer le verdict dans le cache (verify) » : après le calcul de `hash`, si
   `verify-raw-tests.sh empty-hash "$hash"` renvoie BLOCK, OU si `raw-gate.txt` commence par BLOCK
   (ou est absent alors que la condition verify est vraie), forcer `verdict=BLOCK` et
   `reason` = la raison de la porte ; afficher une ligne `::error::` avec cette raison.
   Le verdict PASS ne doit jamais être enregistré dans ces cas.
d) Ajouter aussi la porte empreinte vide dans la réutilisation du cache (étape « Charger le cache des
   verdicts ») : un PASS en cache avec un hash vide n'est jamais réutilisé.

### 3. Tests (obligatoires)

Nouveau `opencode/tests/verify-raw-tests-test.sh` (style des tests existants, `lib.sh`,
enregistré dans `opencode/tests/run-all.sh`) couvrant :
1. extract-cmds : 0, 1 et 2 commandes déclarées.
2. run : commande verte → rc=0, sortie dans --out ; commande rouge → code 1, `### rc=1`.
3. gate : vraie sortie pytest verte (session starts + `N passed`) → PASS ; seulement `N passed`
   sans session → BLOCK ; `1 failed` → BLOCK ; log vide → BLOCK ; `### rc=2` → BLOCK ;
   sortie flutter `All tests passed!` → PASS.
4. empty-hash : hash vide → BLOCK ; autre hash → PASS.
Étendre `opencode/tests/verify-workflow-test.sh` (ou équivalent) pour vérifier que les nouvelles
étapes existent et sont conditionnées au verify.

Lancer : `bash opencode/tests/verify-raw-tests-test.sh`, `bash opencode/tests/verify-workflow-test.sh`,
`shellcheck -x opencode/*.sh` et `actionlint -ignore 'SC2129' .github/workflows/*.yml` si disponibles.
Coller la sortie brute dans `/tmp/task_done.md`.

## Interdits

- Affaiblir ou contourner buildGuard, verify-mech-checks, reject-cache-hit, verify-status-gate,
  lifeos-guard : uniquement des AJOUTS fail-closed.
- Toucher la boucle `retry_blocked` (faux vert connu, hors périmètre).
- Noms de produit, chemins métier, IDs d'ISC/feature en dur.
- Push, merge, main : le workflow pousse lui-même la branche et ouvre la PR brouillon.

## Fin

`/tmp/task_done.md` : 1re ligne `{"status":"pass"}` si les tests ci-dessus passent, sinon
`{"status":"fail"}` ; puis la liste des fichiers modifiés (fichier:ligne) et la sortie brute des tests.
