# Antenly fr-01 — Build S4.2 (Nix 2026-12-10 14:25 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `6876c2225f8749e7c68f300150aaf9780ccca4f0`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge**, phase build. Étape 4 déjà signée (S4.1). Une seule tranche Serena : **S4.2**.

## Tranche S4.2
Ancre : `scripts/capture.sh` (manifest) — compléter `scripts/ingest/` (`audit_gaps`, `soak_report`, `uptime`, `inventory_check`, `cost_report`, et si besoin `collect_manifest`) sur le manifeste réel.
- Code si le code manque ; preuves selon Test Strategy pour les ISC **prouvables sans soak 24 h**.
- **Préfère ne pas modifier `scripts/capture.sh`** si les scripts d’ingest se prouvent sans (évite de périmer ISC-7). Si tu dois le modifier : **garde** la modification, puis **rejoue ISC-7** dans ce même run (ffprobe tap + `pytest api/tests/ingest/test_capture_tap.py`) et coche ISC-7 via `ISATool tick --evidence` **après** la preuve verte — sinon la signature carry refuse le push (BuildGuard stale ISC-7). Le rejeu ISC-7 n’est pas une case S4.2 : c’est uniquement la condition de livraison si `capture.sh` change.
- Coche **uniquement** les ISC de S4.2 que tu prouves vraiment (`ISATool tick --evidence` après preuves). Ne touche plus aux fichiers après les ticks.

**Ne coche pas ISC-2** (24 h). Ne lance pas verify. Ne recolle pas un SHA. N’écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S4.3+, S5+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, scripts, capture.sh modifié oui/non, ISC-7 rejoué oui/non, ISC cochés, ISC-2 `[ ]`).
