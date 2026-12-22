# Build & mesures complètes — fingerprint-engine (PR #101)

Le moteur Rust (`antenly-core`, `antenly-cli` avec CQT + union) et les scripts d'évaluation sont déjà sur la branche (`677ac22e`).
Objectif unique de cette passe : exécuter les mesures complètes, corriger uniquement si un test échoue, et cocher les ISC qui passent réellement via `bun LIFEOS/TOOLS/ISATool.ts` (JAMAIS d'édition manuelle de `ISA.md`).

## Actions prioritaires (dans l'ordre, sans perdre de temps)
1. Ajouter `/home/runner/.cargo/bin` au `PATH` si `cargo` n'y est pas, vérifier `cargo build --release` et `pytest engine/tests`.
2. Re-vérifier et cocher immédiatement via `ISATool.ts` les ISC déjà verts : `ISC-18` (fanout) et `ISC-19` (densité + `docs/fingerprint-density-stability.md`).
3. Lancer les évaluations complètes (sans `--limit=100` quand faisable dans le temps imparti, en commençant par les plus rapides) :
   - `ISC-12` (CQT + union strictement meilleure que landmark seul),
   - `ISC-16` (tolérance par axe / 0 mauvais morceau),
   - `ISC-8` (pitch ±5 % ≥ 85 %) et `ISC-11` (vitesse ±1 % ≥ 95 %) sur l'échantillon complet (10 000 extraits si réalisable dans le budget temps, sinon consigner la limite exacte),
   - `ISC-2` (faux positifs < 0,1 % sur 100 000 extraits hors catalogue).
4. Pour `ISC-4` (perf 30 jours < 60 s, qui demande ≥ 8 cœurs alors que le runner en a 4) et `ISC-23` (comparatif externe `acr-senegal` hors dépôt), ne rien inventer et ne pas cocher si non prouvé : consigner le blocage matériel/externe exact.
5. Règles strictes : zéro édition manuelle de `ISA.md` (`ISATool.ts` uniquement), jamais de `git push` ni `git merge`.