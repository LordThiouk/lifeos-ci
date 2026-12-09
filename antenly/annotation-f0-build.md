# Antenly annotation — F0 : ancres void + rejeu A1–A4 (Nix 2026-12-09 17:40 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26` @ tête courante.
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Ton rôle : **Forge**. Job F0 seulement.

## Contexte (bloquant)
La garde FullRun refuse la signature carry : **46 ISC** ancrées sur `[@b485c5d]` (SHA hors lignée de HEAD) + **ISC-32** et **ISC-43** sans ancre. Sans les décocher, aucun job ne peut signer. Nix impose le rejeu **par feature** ensuite.

## Étape 0 — Décocher les preuves void (obligatoire avant A1–A4)
Pour chaque ISC cochée dont la ligne `## Verification` porte `[@b485c5d]` (ou tout `[@sha]` qui n'est **pas** ancêtre de `HEAD`) :
1. Vérifie `git merge-base --is-ancestor <sha> HEAD` → échoue.
2. **Décocher** via ISATool (untick / uncheck). Motif : ancre hors lignée, preuve à rejouer dans le job de sa feature — **ne recolle aucun SHA**.
3. Idem pour **ISC-32** et **ISC-43** si sans `[@sha]` valide / hors lignée (scope:human : décocher l'ancre machine ; ne pas inventer de human-sig).

Ne recocher **aucune** de ces ISC dans ce job (F1+ viendront après).

## Étape 1 — Rejeu F0 (A1–A4) seulement
Pour chaque case, **rejoue réellement** le contrôle sur la tête courante :

| Case | Commande |
|------|----------|
| A1 | `cd api && uv run pytest tests/annotation/test_correction_rates.py -k no_kappa` |
| A2 | `cd api && uv run pytest tests/annotation/test_correction_trace.py -k keeps_original` |
| A3 | recensement `review-750-frozen` **ou** `uv run pytest tests/annotation/test_sampling.py -k no_manual_filter` (contrôle qui prouve A3 sur cette tête ; pas encore la tranche règle-87) |
| A4 | `cd api && uv run pytest tests/annotation/test_review_census.py -k model_only_excluded` |

- PASS → **ISATool tick --evidence** (SHA de la tête où ça a tourné). Ne recolle pas un SHA sans rejouer.
- FAIL → décocher et expliquer.

## Contrôles à citer (pas recocher ici si humains)
- **ISC-32** : `uv run pytest api/tests/annotation/test_correction_rates.py -k interval` (Wilson 95 %, demi-largeur). Rejoue une fois pour le rapport ; laisse la case selon étape 0.
- **ISC-43** : `uv run pytest api/tests/annotation/test_manifest_hash.py -k thresholds` (porte des seuils ratifiés). Idem.

## Interdits
Pas F1+, freeze-750, F6, verify, max, merge, push main, force-push, model=, task.yml ISA, carry à la main.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
1re ligne : `{"status":"pass"}` ou `{"status":"fail"}`
Puis : liste des ISC décochées (étape 0) ; tableau A1–A4 → pass/fail → commande → SHA si recochée ; résultat brut ISC-32 / ISC-43.
