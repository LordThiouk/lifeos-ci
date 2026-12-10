# Antenly fr-01 — Build S5.1 (Nix 2026-12-10 16:55 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `f82197c3`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Aditi Sharma (UI)**, phase build. S4.4 est faite et **signée étape 4**. **Une seule tranche** : **S5.1**.

## Tranche S5.1
Ancre : `docs/PRD.md:90` (Vue live) et `api/src/antenly_api/security/app.py:649` (routes).
Mur des chaînes radio et TV en vert et rouge, fiche chaîne, états et couverture horaire.

- Code si le code manque ; preuve : contrat de route vérifié par test API **plus** ISC-13 (déjà `[x]` — ne la décoche pas ; rattache la preuve UI sans rejouer le soak).
- Commit tôt (dans les ~5 premières minutes) dès qu'il y a du code/tests.
- Coche **uniquement** les features propres à S5.1 après preuve réelle (`ISATool tick --evidence`) — typiquement la feature Remaining Work / UI mur si présente. **Ne coche pas ISC-2.**
- Si tu modifies un fichier cité par une autre preuve : **garde** la modification, documente-la, et **ne la rejoue pas ici** — job séparé.

Ne lance pas verify. Ne recolle pas un SHA. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S5.2+, ISC-2.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (fichiers, features cochées, ISC-2 `[ ]`).
