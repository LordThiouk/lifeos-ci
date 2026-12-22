# Reprise et finalisation : logs internes OpenCode + garde-fous de rôle stricts + diagnostic notify.sh

Tu travailles sur la branche `fix/internal-logs-and-role-guards` de `LordThiouk/lifeos-ci`.
Le commit WIP `0d294cb8` a déjà écrit le gros de l'implémentation :
- `opencode/internal-logs.sh`
- `opencode/role-guard.sh`
- `.github/workflows/_agent-run.yml`
- `opencode/config/opencode.json`
- `opencode/wippush.sh`
- `opencode/tests/internal-logs-test.sh`
- `opencode/tests/role-guards-test.sh`
- `opencode/tests/run-all.sh`

## Objectifs (strictement génériques, aucun nom de produit ou chemin métier en dur)
1. **Vérifier et exécuter toute la suite de tests** :
   - Lance `bash opencode/tests/run-all.sh` ainsi que `bash -n` sur tous les scripts modifiés/ajoutés et la validation YAML de `.github/workflows/_agent-run.yml` et JSON de `opencode/config/opencode.json`.
   - Corrige tout échec ou bug dans `internal-logs.sh`, `role-guard.sh`, `_agent-run.yml`, `wippush.sh` ou leurs tests.
2. **Contrôler les deux exigences métier** :
   - **Logs internes OpenCode pour tous les agents/étapes** : vérifier que la capture/archivage des logs internes OpenCode fonctionne pour tous les agents (`task`, `isa-vera`, `isa-serena`, `isa-build`, `isa-verify`, `isa-max`, etc.) même en cas d'échec/timeout/quota, avec masquage strict des secrets (tokens, clés, Authorization, variables sensibles) avant tout affichage ou upload d'artefact.
   - **Garde-fou de rôle strict par étape** : vérifier qu'aucun agent ne peut pousser des fichiers hors de son périmètre (en particulier `isa-serena` : plan/architecture/`ISA.md` uniquement, jamais de code produit).
3. **Diagnostic du `notify.sh` (`HTTP 400`)** :
   - Lis `opencode/notify.sh` (sans jamais afficher ni logger de secret) pour vérifier le format JSON / en-têtes / payload envoyé au webhook.
   - Si tu trouves un bug évident de formatage JSON ou d'échappement qui cause un `HTTP 400`, corrige-le avec un test unitaire dans `opencode/tests/` ; sinon documente la cause exacte dans le résumé sans toucher à `notify.sh`.
4. **Ne pas toucher** à l'ordre des modèles dans `models.txt` (garder `deepseek-v4.1-flash-free` en tête).
5. **Commit propre et prêt pour PR** :
   - Assure-toi que tous les tests passent à 100%, fais un commit propre sur `fix/internal-logs-and-role-guards`, et termine proprement.
