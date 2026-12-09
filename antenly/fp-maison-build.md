# Antenly fingerprint maison — Build 2.1a (Nix 2026-12-09 22:50 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `84010da45572647b7b7a38e49a56a23b2d8cd7b3`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge**, phase build. Une seule tranche. Le job 2.1 monolithique a timeout — ne le reconstitue pas.

## Contexte (plan Serena Vague 2)
**2.1** complet = conteneur séparé sur le jeu gelé + exécuter pics et simhash en lignes séparées + artefact neutre à six champs hors dépôt + 0 octet acr dans antenly.
Ancres : `CLEANROOM.md:2` ; ISA plan Serena Vague 2 ligne 2.1.
**ISC-20 reste hors coche** (critère groupé Papa ; clôture plus tard).

## Tranche 2.1a seulement (cette run)
Scaffold harness clean-room **sans** exécuter pics/simhash ni produire les six mesures :
1. Dockerfile / compose / script d'entrée pour un conteneur **séparé** monté sur le jeu gelé (Vague 0 déjà livré).
2. Points de montage documentés ; isolation réseau si pertinent.
3. Preuve automatisée : **0 octet de code/format/paramètre acr-senegal** dans antenly (inventaire + test ou script nommé).
4. Note courte dans `## Verification` : 2.1a livré ; pics/simhash et artefact six champs = **2.1b** (hors scope).

Si le harness existe déjà : dis-le, rejoue la preuve 0 octet acr, ne recois pas 2.1b.
Coche seulement ce que **2.1a** prouve (pas ISC-20). Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de 2.1b, 2.2+, merge, push main, force-push, model=, task.yml ISA, verify, max, close.
Ne coche pas ISC-20. Ne lance pas verify.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, fichiers harness, preuve 0 octet acr, ticks).
