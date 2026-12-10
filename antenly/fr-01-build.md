# Antenly fr-01 — Build S5.2 (Nix 2026-12-10 17:15 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `63a219c26a12`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Aditi Sharma (UI)**, phase build. S5.1 est faite et **signée étape 4**. **Une seule tranche** : **S5.2**.

## Tranche S5.2
Ancre : `docs/PRD.md:212` (console client) et `tools/inventory/pool_console.py:125` (main).
Console des flux privés du seul client propriétaire, provenance enregistrée par source.

- Code si le code manque ; preuve : `uv run pytest tools/inventory/tests/test_pool_private.py` (ISC-29 de inventory-url-pool) et ISC-21 (provenance).
- Commit tôt (dans les ~5 premières minutes) dès qu'il y a du code/tests.
- Coche **uniquement** les features propres à S5.2 après preuve réelle (`ISATool tick --evidence`). **Ne coche pas ISC-2.**
- Si tu modifies un fichier cité par une autre preuve : **garde** la modification, documente-la, et **ne la rejoue pas ici** — job séparé.

Ne lance pas verify. Ne recolle pas un SHA. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S5.3+, ISC-2.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (fichiers, features cochées, ISC-2 `[ ]`).
