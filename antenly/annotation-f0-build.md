# Antenly annotation — Rejeu preuves F0 (A1–A4) (Nix 2026-12-09 17:40 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `9ad39f394377`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Forge**. **Un seul job** : rejouer les contrôles de **F0** seulement.

## Cases F0
- **A1** — aucune mesure kappa / inter-annotateurs. Preuve : `uv run pytest api/tests/annotation/test_correction_rates.py -k no_kappa` (et scan source si besoin).
- **A2** — corrections gardent la valeur d'origine. Preuve : `uv run pytest api/tests/annotation/test_review_v1_manifest.py -k a2` et/ou `test_correction_trace.py -k keeps_original`.
- **A3** — tirage PRNG ou recensement complet (pas de choix manuel). Preuve actuelle : recensement `review-750-frozen` (750 reviewed) **ou** règle des 87 si tu la codes ici — mais ce job est **rejeu de preuve**, pas la tranche règle-87 (tranche suivante). Rejoue le contrôle qui prouve A3 sur la tête courante.
- **A4** — `Corpus.measured` = REVIEWED seulement. Preuve : tests de taux / `measured` (ex. `test_correction_rates` / périmètre mesuré).

## Obligation
Pour chaque case : **rejoue réellement** le contrôle sur la tête courante.
- Si PASS → recocher via **ISATool tick --evidence** (SHA de la tête où ça a tourné). **Ne recolle pas** un SHA sans rejouer.
- Si FAIL → **décocher** via ISATool et expliquer pourquoi dans task_done.
Ne touche pas F1+, freeze-750, F6. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"}
Puis tableau : case → pass/fail → commande → SHA si recochée.
