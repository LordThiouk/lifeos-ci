# Antenly fingerprint maison — Build 1.4 (Nix 2026-12-09 17:20 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `36275894f9f5`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge**, phase build. Une seule tranche.

## Tranche
**1.4 Taille d'empreinte** — octets/heure et octets/contenu depuis le cache `out/fp2/*.npz`.
Ancres : `scripts/corpus/preannot/fprint.py:290` (`get_prints`), `:41` (`FP_VERSION`) ; `replay.py:689` (`_engine_params`).
Preuve : script de somme d'octets normalisée par durée ; valeur brute consignée, unité explicite.

Si le code/tests sont déjà sur la branche et verts : dis-le, ne recode pas pour la forme, rejoue la preuve et coche **seulement** ce qui est prouvé pour 1.4.
**Ne coche pas ISC-20.** Ne recolle pas un SHA. Une preuve périmée se rejoue. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, 2.x+.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, code ajouté ou déjà présent, ticks).
