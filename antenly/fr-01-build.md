# Antenly fr-01 — Build S5.3 (Nix 2026-12-10 17:45 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `4469d1b348ac`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Aditi Sharma (UI)**, phase build. S5.2 est faite et **signée étape 4**. **Une seule tranche** : **S5.3**.

## Tranche S5.3
Ancre : `docs/PRD.md:395` (modèle Channel) et `docs/PRD.md:221` (fiche chaîne).
Éditeur de cadence et affichage de la provenance dans la fiche.

- Code si le code manque ; preuve : `uv run pytest api/tests/ingest/test_cadence_validation.py` (ISC-14) et provenance_audit (ISC-21).
- Commit tôt (dans les ~5 premières minutes) dès qu'il y a du code/tests.
- Coche **uniquement** les features propres à S5.3 après preuve réelle (`ISATool tick --evidence`). **Ne coche pas ISC-2.**
- ISC-14 et ISC-21 déjà `[x]` : ne les décoche pas ; rattache la preuve UI si besoin sans rejouer le soak.
- Si tu modifies un fichier cité par une autre preuve : **garde** la modification, documente-la, et **ne la rejoue pas ici** — job séparé.

Ne lance pas verify. Ne recolle pas un SHA. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S6+, ISC-2.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (fichiers, features cochées, ISC-2 `[ ]`, liste courte des ISC encore `[ ]`).
