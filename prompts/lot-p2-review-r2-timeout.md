# Revue lot P2 — R2 wrapper timeout (PR #94)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p2-chain-timeout-2155` (PR #94 brouillon, HEAD ~`3634ac2`).

## Périmètre STRICT

- `opencode/isa-pipeline-timeout.sh`
- `opencode/tests/isa-pipeline-timeout-test.sh`

Ignore workflows, advance/wake, routeur (R1).

## Mission

Revue **lecture seule**. Vérifie les 4 mécanismes timeout/watchdog/checkpoint.

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt (pas de `REVIEW-*.md`).

## Points obligatoires

1. **Early-exit** : livrable complet+valide (`status` pass|fail **et** `complete:true`) → kill enfant, `verdict=DONE`, exit 0 ; `pass=false` / `isc_checked=false` dans le status file (preuve ≠ faux PASS ISC).
2. **Idle watchdog** : défaut **240 s** sans croissance du log → kill + `next_model` via `models.txt` (temps restant), exit **75**.
3. **Soft-timeout** : défaut `timeout - 5 min` (ex. **23** si 28) :
   - livrable complet → DONE exit 0
   - sinon PARTIAL + checkpoint, exit **0** (CI non rouge)
   - **jamais** `pass=true` / **jamais** `isc_checked=true` sans preuve
4. **Reprise PARTIAL** : max **2** / cellule puis pause (exit **76**) + alerte.
5. Tests unitaires couvrent early-exit, idle→next model, soft PARTIAL vs DONE, plafond 2 reprises (`bash opencode/tests/isa-pipeline-timeout-test.sh`).

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
