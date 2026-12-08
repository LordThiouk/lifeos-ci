# FR-01 — retour build V1c (ISC-22 + ISC-13) / PR #53

Branche : `isa/fr-01-vera-2026-11-26` (tête attendue `1bbf95b`).
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
**FullRun étape build seulement** (`chain_enabled=false`, `start_step=build`, `stop_after_step=build`). Pas de vera, pas de serena, pas de verify, pas de close.
**Sans paramètre model.**

## Interdit
- Aucune fusion, aucune fermeture de PR, aucun push sur `main`, aucun force-push.
- Ne commence pas V2. Ne touche pas #52 / annotation-tool.
- N'ajoute **aucun** prompt ni compte rendu de run dans le dépôt.
- N'affiche jamais de secret / clé.

## Corriger UNIQUEMENT les 2 bloquants (VERIFY-FR01-V1.md / CR BLOCK)

### 1) ISC-22 — plus aucune liste fixe de chaînes
- `scripts/capture.sh` fige six chaînes dans `STATIONS=(...)`. Supprimer toute liste fixe de chaînes dans le **code** et la **config**.
- Le test `api/tests/ingest/test_open_catalogue.py` doit aussi scanner les **scripts shell** (`.sh`) et la **config**, pas seulement `.py`/`.sql`.
- Preuve : pytest ISC-22 concerné + scan qui échouerait si `STATIONS=(` revenait.

### 2) ISC-13 — chaîne-heure absente = trou
- Une chaîne-heure **entièrement absente** doit compter comme un trou (pas un OK silencieux).
- Ajouter le **test** de ce cas dans la suite couverture.
- Adapter `antenly_api.eval.coverage` pour que le seuil « 100 % des chaînes-heures » tienne (ensemble attendu / détection d'absence).

## ISA
- Ne coche un critère (ISC-22 / ISC-13) via ISATool **que si** sa preuve tient vraiment.
- Si une case était cochée à tort et que la preuve échoue encore : ne la laisse pas cochée sans preuve (décoche via ISATool si besoin).

## Push
- `gitleaks` clean avant push.
- Push **uniquement** sur `isa/fr-01-vera-2026-11-26`.
- Ne laisse aucun `VERIFY-*.md`, prompt, ni rapport de run.
- Sortie job : SHA tête, fichiers changés, extrait ISA (phase/progress + ISC-22/13).

Ne lance pas antenly-ci (le coordinateur s'en charge).
