# Antenly fr-01 — Build S4.2 (Nix 2026-12-10 13:45 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `6876c2225f8749e7c68f300150aaf9780ccca4f0`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge**, phase build. Étape 4 déjà signée (S4.1). Une seule tranche du plan Serena.

## Tranche S4.2 seulement
Ancre plan Serena : `scripts/capture.sh` (manifest) — compléter `scripts/ingest/` (`audit_gaps`, `soak_report`, `uptime`, `inventory_check`, `cost_report`) sur le manifeste réel.
- Code si le code manque ; tests / commandes de preuve selon Test Strategy pour les ISC que tu peux prouver **sans soak 24 h**.
- Coche **uniquement** les ISC de S4.2 que tu prouves vraiment, via `ISATool tick --evidence` **après** les preuves vertes. Ne touche plus aux fichiers après le tick.

**Ne coche pas ISC-2** (test 24 h reste à faire). Ne lance pas verify. Ne recolle pas un SHA. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, S4.3+, S5+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, scripts, ISC cochés, ISC-2 `[ ]`).
