# Antenly fingerprint maison — Build 2.1 (Nix 2026-12-09 17:40 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `84010da45572`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge**, phase build. Une seule tranche.

## Tranche
**2.1 Conteneur clean-room acr** — monter un conteneur séparé monté sur le même jeu gelé ; exécuter pics et simhash en lignes séparées (décision Papa 4 `(b)`).
Ancres : `CLEANROOM.md:2` ; ISA décisions clean-room.
Preuve : artefact neutre JSON/Markdown à six champs, hors dépôt ; aucune dépendance acr dans antenly.

Si le code est déjà sur la branche : dis-le, rejoue la preuve, coche seulement ce qui est prouvé pour 2.1.
**Ne coche pas ISC-20.** Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, 2.2+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, code, ticks).
