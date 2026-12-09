# Antenly fr-01 — Build (Nix 2026-12-09 00:20 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge seule**, phase build. Suis le FullRun pour la tranche demandée sur cette branche.

## Tranche de ce job (une seule)
**S0.1 (V0 — Harnais de preuve d'abord)** — ancre `scripts/capture.sh:157` (manifest) et patron `scripts/corpus/audit_manifest.py:1` : créer `scripts/ingest/` (audit_gaps, soak_report, uptime, inventory_check, cost_report) et les fixtures sous `api/tests/ingest/`. Preuve : `uv run pytest api/tests/ingest --collect-only` puis les commandes ISC-1, ISC-2, ISC-3, ISC-6, ISC-8, ISC-10 et ISC-20 rouges pour la bonne raison. Dépend de : aucune.

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur la branche ISA.
- Pas de close. Pas de verify. Pas de max.
- Ne lance pas d'autre tranche (S0.2, V1…). Ne touche pas ISC-23 / S4.4 au-delà de ce que S0.1 exige.
- Auteur commits : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Le harness pousse. Ne touche pas `.fullrun`.

## /tmp/task_done.md (une seule écriture, dernier acte)
Écris `/tmp/task_done.md` **une seule fois** :
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
- Puis résumé factuel (SHA, fichiers créés, collect-only, ISC rouges).
- Interdit : second `>` ; interdit de terminer sans ce fichier.
