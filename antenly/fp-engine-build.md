# Antenly fingerprint-engine — Build (2026-12-22)

Dépôt antenly, branche `isa/fp-engine-2026-12-21` (PR #101). ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`. Aucun écran : tout est `code`.
IGNORE la branche orpheline `build/ISA/F0-51080885164` (ne la merge pas, ne la reprends pas).

## Objectif
Avancer les 7 ISC restants : ISC-2, 4, 8, 11, 12, 16, 23.
- **Priorité : ISC-23** (comparatif contre le moteur de référence acr-senegal sur le même corpus, catalogue et barème ; le moteur de référence est exécuté à part, aucun de son code n'entre dans le dépôt). Définis l'outil (« à définir au build ») et construis-le.
- Toute mesure ou vérification faisable en CI pour ISC-2, 8, 11, 12, 16. Les sondes existent dans `api/src/antenly_api/eval/fingerprint.py`.
- Signale clairement dans les preuves ce qui dépend d'un runner à 8 cœurs ou plus (ISC-4, `engine/tests/test_index_perf.py`) ou du corpus audio privé s'il est absent. Ne fabrique aucune mesure et ne coche pas ce que tu n'as pas mesuré.

## Preuves
Lance `cargo test` (toolchain : `rustup default stable` si aucune par défaut) et `pytest engine/tests`, puis les sondes possibles. Consigne les chiffres exacts.

## Règles
- Toute modification d'`ISA.md` passe par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main).
- Clean-room : aucun code concurrent, aucun appel réseau sortant dans le moteur.
- Pas de merge, pas de push sur main, pas de force-push. Ne touche pas `.fullrun`.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
