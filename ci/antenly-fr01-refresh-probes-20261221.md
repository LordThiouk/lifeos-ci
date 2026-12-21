# Task — Rafraîchir les sondes réseau ISC-21 sur `antenly` (`isa/fr-01-vera-2026-11-26`)

## Contexte
Sur la PR #53 (`isa/fr-01-vera-2026-11-26`), `Max` a bloqué `F0+F1+F2+F3+F4+F5+F6` le 2026-12-21 à 07:05 UTC parce que les sondes d'inventaire dataient du `2026-12-14` (> 7 jours) :
`uv run --project api python -m antenly_api.ingest.provenance_audit` → exit 1 (103 violations « joignable sans sonde de moins de 7 jours »).

## Objectif
Rafraîchir les sondes réseau de l'inventaire sur ce runner GitHub Actions (`ubuntu-latest`) afin que :
1. `cd api && uv run python -m antenly_api.ingest.provenance_audit` retourne **exit 0** (0 violation, sans `--now`),
2. `uv run --directory api pytest tests/ingest/test_provenance_audit.py -q` soit **100 % vert**,
3. `cd tools/inventory && uv run python report.py --check` passe (rapport et inventaire cohérents, zéro média audio/vidéo versionné),
4. Si la preuve de `ISC-21` dans `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` cite l'ancienne date du 2026-12-14, la mettre à jour **uniquement via `bun LIFEOS/TOOLS/ISATool.ts`** (jamais d'édition manuelle sur `ISA.md`), puis exécuter `bun LIFEOS/TOOLS/ISATool.ts verify MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

## Étapes attendues
1. Vérifier que `ffmpeg` est installé (`command -v ffmpeg || (sudo apt-get update -qq && sudo apt-get install -y -qq ffmpeg)`).
2. Inspecter rapidement comment les sondes de `2026-12-14` avaient été appliquées dans le dépôt (`git log -n 10 --oneline -- data/inventory` et `tools/inventory/probe.py --help`).
3. Lancer les sondes réelles via `tools/inventory/probe.py` (ex. `cd tools/inventory && uv run python probe.py --pass 1 --workers 12` ou le nombre de workers sûr adapté pour rester largement sous le timeout, puis régénérer les rapports avec `uv run python report.py` et vérifier `uv run python report.py --check`).
   - Ne jamais fabriquer, antidater ou falsifier une sonde ou un résultat. Toute chaîne qui ne répond pas passe honnêtement en `non_verifiable` selon les règles exactes de `tools/inventory/probe.py`.
4. Vérifier `cd api && uv run python -m antenly_api.ingest.provenance_audit` (attendu : exit 0, 0 violation) et `uv run --directory api pytest tests/ingest/test_provenance_audit.py -q` (attendu : 100 % passed).
5. Si `provenance_audit` = exit 0 et `pytest` = passed :
   - Mettre à jour la preuve de `ISC-21` dans `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` uniquement via `bun LIFEOS/TOOLS/ISATool.ts` (ne toucher aucune autre ISC ni aucune signature `HUMAIN`), puis `bun LIFEOS/TOOLS/ISATool.ts verify`.
   - Vérifier `git status` (zéro fichier audio/vidéo, zéro fichier temporaire).
   - Commit propre + push sur `isa/fr-01-vera-2026-11-26` : `chore(inventory): refresh ISC-21 network probes 2026-12-21 [skip ci]`.
6. Écrire `/tmp/task_done.md` avec première ligne `{"status":"pass"}` (ou `{"status":"fail"}` + diagnostic précis si un blocage réel empêche `provenance_audit` de passer à exit 0), suivi du résumé chiffré (entrées, joignables, non_verifiable, exit codes, SHA du commit).

## Interdictions absolues
- Ne pas toucher à `main`, ne pas merger, ne pas modifier les règles métier de `provenance_audit.py` pour contourner la limite de 7 jours.
- Ne jamais éditer `ISA.md` à la main (`Edit`/`Write`/`sed`).