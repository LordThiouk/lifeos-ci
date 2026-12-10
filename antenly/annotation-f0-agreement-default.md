# Antenly annotation — F0 agreement.py défaut review-750 (Nix 2026-12-10 03:15 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ `4cba3649f147590dbaa1831d7a29ea588cba8788`.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Engineer**, phase build. **Un seul défaut**. Pas d'ISC-26 ici, pas de F6, pas de verify.

## Constat (déjà vérifié)
- A1 lit `freeze-750` : **fermé** (`api/tests/annotation/test_correction_rates.py` L584–586).
- Contournement FROZEN `freeze.py` : **fermé** (`SEAL_FILES` + `_refuse_existing_seal` L1215–1242).
- Défaut ouvert : `scripts/annotation/agreement.py` L42–43 pointe encore `review-v1` / `manifest-review-v1.json`.

## Correctif
Changer le défaut pour le recensement officiel **review-750** :
- `REVIEW_DIR` → `data/annotation/review-750`
- `DEFAULT_MANIFEST` → `manifest-review-750.json`
Adapter seulement les tests qui assertent le **défaut** (les fixtures/chemins explicites `review-v1` historiques peuvent rester explicites).

## Après commit
Si FullRunBuildGuard signale `stale`, rejoue et recocher via `ISATool tick --evidence` **uniquement** les ISC dont la preuve cite `scripts/annotation/agreement.py` (ou le fichier test que tu as modifié).

**Ne coche pas** ISC-6, ISC-10, ISC-26, ISC-32, ISC-43, ISC-47. Ne signe pas l'étape 5. N'écris pas le carry à la main. Ne recolle pas un SHA. Pas de revue.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, Silas, Forge audit, Max F9, close, ISC-26.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, L42–43, cases rejouées).
