# Antenly fingerprint maison — Build 0.2 resign (Nix 2026-12-09 12:30 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `13cb03dfe624`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge seule**, phase build.

## Tranche de ce job (une seule)
**0.2 — Vague 0 Gel commun** (Forge) : le code 0.2 est déjà poussé (catalogue `(c)` + inventaire 610).
- Fichiers 0.2 : `scripts/corpus/preannot/catalog.py`, `api/tests/capture/test_catalog.py`, `data/annotation/pubjingle-truth/catalog-0.2-2026-12-09.json`.
- **Ne rejoue PAS** ISC-1..19 si la garde (lifeos_ref corrigé) les dit frais : règle Papa — seule la feature touchée peut périmer.
- Si une preuve de la feature 0.2 est vraiment périmée : rejoue seulement ce contrôle.
- **Ne coche pas ISC-20.** Ne lance pas la tranche suivante. Ne lance pas verify.

## Interdits
- Pas de merge, pas de push main, pas de force-push, pas de model=, pas de task.yml ISA.
- Pas de close, verify, max. Pas d'autre tranche.
- Ne signe pas le carry à la main — laisse le workflow signer.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis résumé (SHA, garde OK, signature demandée / ticks 0.2 seulement).
