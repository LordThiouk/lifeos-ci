# Antenly fr-01 — Build S4.3 (Nix 2026-12-10 15:20 Dakar, r2)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `1ac955ba128ecb60bd9e8936f90a4b8a4982c7ec`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge**, phase build. S4.1 et S4.2 sont faites. **Une seule tranche** : **S4.3**.
Le run `fr01-s43-1520` a produit le travail mais la porte a refusé le carry (ISC-7, ISC-11 périmés). Reprends S4.3 : code + preuves + re-ancrage.

## Tranche S4.3
Ancre : `api/tests/capture/conftest.py:1` — tests de capture et de flux (reconnect, isolation, HLS, pool, manifeste, cadence, type, échec local).
- Code si le code manque ; preuves selon Test Strategy.
- **Commit tôt** (dans les ~5 premières minutes) dès qu’il y a du code/tests, pour que le démon wippush pousse sur la branche ISA **avant** la signature carry.
- Coche **uniquement** les ISC de S4.3 que tu prouves vraiment (`ISATool tick --evidence` après preuves). ISC listés au plan : ISC-3, ISC-4, ISC-7, ISC-9, ISC-11, ISC-12, ISC-14, ISC-15, ISC-16, ISC-17.
- **ISC-7 et ISC-11 sont à S4.3** : si tu touches leurs fichiers, **rejoue leur preuve et re-coche ici** (ce ne sont pas « d’autres preuves »).
- Si tu modifies un fichier cité par une preuve **hors** de cette liste S4.3 : **garde** la modification, documente-la dans `task_done`, et **ne la rejoue pas ici** — un job séparé le fera.

**Ne coche pas ISC-2.** Ne lance pas verify. Ne recolle pas un SHA. N’écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S4.4+, S5+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers, ISC cochés, fichiers touchant d’autres preuves hors S4.3, ISC-2 `[ ]`).
