# Antenly fingerprint maison — Build 2.2 artefact neutre 6 champs (Nix 2026-12-10 12:50 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `0b827d9531a1f0870b1dc3c0fd98d999248e5e8b`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge**, phase build. Étape 4 déjà signée (2.1b). Une seule tranche.

## Tranche 2.2 — artefact neutre à six champs, hors dépôt
Décision Papa : variantes acr **(b)** pics et simhash en lignes séparées ; clean-room conteneur séparé déjà livré (2.1a/2.1b).

Objectif plan Serena Vague 2.2 : produire l'artefact de référence aux **six champs** (rappel, faux positifs, latence, taille d'empreinte, robustesse au bruit, MP3 64 k), recopié en **nombres seulement**, **hors dépôt** (volume / chemin hors git, jamais commité).

1. Sur le harnais `scripts/corpus/cleanroom/` : sortie de l'artefact neutre JSON/Markdown à six champs par ligne (pics, simhash) + schéma maison si déjà mesurable.
2. Aucun `.py`, format, table ni paramètre acr dans antenly — nombres seulement.
3. Si corpus/acr absents du runner : documente l'absence dans Verification / task_done, livre le schéma + le chemin hors dépôt attendu, ne fabrique aucune mesure.

**Ne coche pas ISC-20** (critère groupé : Papa choisit après les 12 valeurs). Ne lance pas verify. Ne recolle pas un SHA. N'écris pas le carry à la main.

## Interdits
Pas de merge, push main, force-push, model=, task.yml ISA, verify, max, close, Vague 3.x.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
lifeos_ref : `cursor/buildguard-papa-stale-618d`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis résumé (SHA, chemin hors dépôt de l'artefact, état des 12 valeurs / six×deux, ISC-20 `[ ]`).
