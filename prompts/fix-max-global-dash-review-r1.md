# Revue R1 rapide — porte Max global fail-closed

Lecture seule. Aucun commit/push. Branche `cursor/fix-max-global-dash-f30c`.

## Check-list (≤10 min)

1. Lire `opencode/max-global-preflight-gate.sh` + branchement `_agent-run.yml` (`IN_FEATURE` vide + `PREFLIGHT_FEATURE`).
2. Exécuter `bash opencode/tests/max-global-preflight-gate-test.sh` (doit PASS).
3. Adversarial manuel rapide (tmp ISA) — chacun doit REFUSER (rc≠0) :
   - `- [ ] **ANTI-1**` bold
   - `- [ ]ANTI-1` sans espace
   - `* [ ] ISC-C1` (astérisque LifeOS)
   - `## Features (détail)` + `preflight_feature=F1` omettant F3
   - `[scope:human — …]` sur `###` + `[human-sig:pas-un-hmac]`
4. Si tout refuse + tests PASS → CODE OK. Sinon BLOQUANT avec fichier:ligne.

## Livrable OBLIGATOIRE

Écris `/tmp/task_done.md` **immédiatement** en fin d'audit :
- **1re ligne exacte** : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis : `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` + 3–8 lignes de preuves.
Puis arrête-toi.
