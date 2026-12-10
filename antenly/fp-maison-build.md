# Antenly fingerprint maison — Build 2.1b pics/simhash (Nix 2026-12-10 03:15 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `0efd29cb7fa1fcf03f3535fb1313a91b9f75a68e`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge**, phase build. Étape 4 déjà signée (2.1a1+2.1a2). Une seule tranche.

## Tranche 2.1b — pics et simhash seulement
Décision Papa variantes acr **(b)** : deux lignes séparées, **pics** et **simhash**.
Sur le harnais `scripts/corpus/cleanroom/` déjà livré :
1. Deux modes / commandes de référence distincts (pics vs simhash), sans combiner.
2. Documenter dans README / entrypoint comment invoquer chaque ligne (`CLEANROOM_REFERENCE_CMD` ou équivalent).
3. Tests qui prouvent que les deux lignes sont séparées et que le harnais refuse un mélange.

**Hors scope de cette run** : artefact neutre à six champs (= job suivant) ; six mesures réelles (corpus/acr hors dépôt absents) ; Vague 2.2 / 3.x.

**Ne coche pas ISC-20.** Ne lance pas verify. Ne recolle pas un SHA. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, artefact six champs.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, pics/simhash séparés, ISC-20 `[ ]`).
