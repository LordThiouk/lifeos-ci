# Antenly fr-01 — Build S0.1 r2 (Nix 2026-12-09 01:00 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

Ton rôle : **Forge seule**, phase build. Suis le FullRun pour la tranche demandée sur cette branche.

## Tranche de ce job (une seule)
**S0.1 (V0 — Harnais de preuve d'abord)** — ancre `scripts/capture.sh:157` (manifest) et patron `scripts/corpus/audit_manifest.py:1` : créer `scripts/ingest/` (audit_gaps, soak_report, uptime, inventory_check, cost_report) et les fixtures sous `api/tests/ingest/`. Preuve : `uv run pytest api/tests/ingest --collect-only` puis les commandes ISC-1, ISC-2, ISC-3, ISC-6, ISC-8, ISC-10 et ISC-20 rouges pour la bonne raison. Dépend de : aucune.

## Consigne Nix 01:00 — preuves périmées ISC-12, ISC-13, ISC-22
Le build précédent a été bloqué à la signature : preuves ancrées `[@f5a46c8]` devenues périmées (du code a changé depuis).
1. **Rejoue** les contrôles de preuve :
   - ISC-12 : `uv run pytest api/tests/ingest/test_stream_pool.py` (ou équivalent depuis `api/`)
   - ISC-13 : `uv run python -m antenly_api.eval.coverage --window=10s --hourly`
   - ISC-22 : `uv run pytest api/tests/ingest/test_open_catalogue.py`
2. **Ne recocher** un critère que si son contrôle tient, avec une preuve fraîche, **via ISATool tick --evidence** (jamais à la main).
3. Si un contrôle échoue : corrige ce critère dans ce build, puis rejoue-le.
4. Ne signe pas le carry à la main (le workflow signe).

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur la branche ISA.
- Pas de close. Pas de verify. Pas de max.
- Ne lance pas d'autre tranche. Ne ré-ancre pas une preuve périmée sans rejouer son contrôle.
- Auteur commits : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Le harness pousse. Ne touche pas `.fullrun`.

## /tmp/task_done.md (une seule écriture, dernier acte)
Écris `/tmp/task_done.md` **une seule fois** :
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
- Puis résumé factuel (SHA, S0.1, sorties ISC-12/13/22, ticks ISATool).
- Interdit : second `>` ; interdit de terminer sans ce fichier.
