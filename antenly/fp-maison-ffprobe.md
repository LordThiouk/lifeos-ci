# Antenly maison — ffprobe seul, 67 fichiers (Nix 2026-12-10 18:40 Dakar)

Branche `cursor/maison-ffprobe-1840-618d` @ `7f796ec73d31` (ne pousse PAS sur form/isc15… ni sur la branche simhash).
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge**. Job **court et borné**. **Sans agent qui cherche.**

## Faire exactement ceci, dans l'ordre, puis STOP
1. Monter le corpus gelé RO : 67 chemins de `data/annotation/pubjingle-truth/hf-files.txt` depuis HF `LordThiouk/antenly-corpus` (`HF_TOKEN`) hors dépôt (ex. `/tmp/antenly-frozen-corpus`). `export ANTENLY_FROZEN_CORPUS=...`
2. Sur ces 67 fichiers uniquement : `ffprobe` durée de chaque fichier ; somme totale en secondes et en heures.
3. Écrire `/tmp/task_done.md` avec la somme mesurée (nombres réels, jamais inventés).
4. STOP. Ne lance pas rappel, faux positifs, acr-pics, acr-simhash, maison, docker cleanroom, verify. Ne coche pas ISC-20.

## Interdits
Pas de code/binaire acr dans antenly. Pas de merge, push main, force-push, model=, task.yml ISA, SHA recollé, carry à la main. Ne touche pas #41 ni #50.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"}
Puis : n_files, duree_totale_s, duree_totale_h, ISC-20 `[ ]`.
