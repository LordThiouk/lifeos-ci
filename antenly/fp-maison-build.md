# Antenly fingerprint maison — Build 2.1a1 (Nix 2026-12-10 00:00 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `84010da45572647b7b7a38e49a56a23b2d8cd7b3`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge**, phase build. Une seule tranche. Les jobs 2.1 et 2.1a ont timeout — ne les reconstitue pas.

## Tranche 2.1a1 seulement
Livrer **uniquement** le harnais clean-room dédié :
1. Dockerfile du conteneur séparé (référence acr exécutée à part, hors antenly).
2. compose (ou équivalent) et script d'entrée.
3. Points de montage documentés sur le jeu gelé (Vague 0 déjà livré).

**Hors scope de cette run** : preuve « 0 octet acr » (= job 2.1a2 plus tard) ; pics/simhash ; artefact six champs ; 2.1b.

Si ces fichiers existent déjà : dis-le, ne les réécris pas sans besoin, note dans `## Verification` que 2.1a1 est livré.
Coche seulement ce que **2.1a1** prouve. **Ne coche pas ISC-20.** Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de 2.1a2, 2.1b, 2.2+, merge, push main, force-push, model=, task.yml ISA, verify, max, close.
Ne lance pas verify.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers Dockerfile/compose/entrée, ticks).
