# Antenly fingerprint maison — Build (Nix 2026-12-09 01:00 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `e5a897f`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge seule**, phase build. Suis le FullRun pour la tranche demandée sur cette branche.

## Tranche de ce job (une seule)
**0.1 — Vague 0 Gel commun** (Forge) : geler les 67 fichiers / 190 décisions : sha256 de la vérité et de `items.json`.
Ancres : `data/annotation/pubjingle-truth/truth-2026-11-15.json` ; `scripts/corpus/preannot/replay.py:79` (`ITEMS_NAME`).
Preuve : recompte indépendant 190 items + sha256 identiques à `.fullrun/verify-isc15_BENCH.md` (lecture seule). Dépend de : aucune.

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur la branche ISA.
- Pas de close. Pas de verify. Pas de max.
- **Ne rouvre pas** les choix ISC-20. **Ne coche pas ISC-20.**
- Ne lance pas d'autre tranche (0.2, Vague 1…).
- Auteur commits : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Le harness pousse. Ne touche pas `.fullrun`.

## /tmp/task_done.md (une seule écriture, dernier acte)
Écris `/tmp/task_done.md` **une seule fois** :
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
- Puis résumé factuel (SHA, sha256 gelés, recompte 190).
- Interdit : second `>` ; interdit de terminer sans ce fichier.
