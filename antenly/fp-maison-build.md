# Antenly fingerprint maison — Build 2.1a2 (Nix 2026-12-10 02:45 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `fa14c6c49efbc4885be907d776625e470e35ccb8`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge**, phase build. Une seule tranche. 2.1a1 (harnais clean-room) est déjà livré — ne le reconstitue pas.

## Tranche 2.1a2 seulement
Preuve mécanique **« 0 octet de code acr dans antenly »** sur le harnais clean-room déjà livré (`scripts/corpus/cleanroom/` + `api/tests/capture/test_cleanroom.py`).

Ancres ISA (commandes Clean-room, ~L206–L213) :
1. `git ls-files scripts/corpus/preannot api | grep -Ei 'fp_offline|fp_engine|acrcloud|keys\.json'` → **0 ligne**.
2. `grep -RIn 'fp_offline\|fp_engine\|acrcloud' scripts/corpus/preannot api/tests` → **0 occurrence**.
3. Le harnais clean-room ne copie aucun code / format / table / paramètre acr (Dockerfile COPY limité à `entrypoint.sh` ; compose monte la référence en `:ro` hors dépôt).

Consignes la preuve dans `## Verification` (sortie des commandes + test pytest qui l'ancre si tu en ajoutes un). Ne recois pas les six mesures ni l'artefact six champs (= 2.1b / 2.2).

**Ne coche pas ISC-20.** Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de 2.1b, 2.2+, merge, push main, force-push, model=, task.yml ISA, verify, max, close.
Ne lance pas verify.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, commandes 0 octet, ticks — ISC-20 toujours `[ ]`).
