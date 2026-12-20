# Forge-code (build) — re-signature étape 4 après vera + serena — antenly fr-01 (PR #53)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` (PR #53), tête attendue `7dc3d9034ecc268b524b2fa709f6960683e5da6d`. ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Source de vérité : `docs/audit-coverage-2026-11-10.md` > `docs/PRD.md` > ISA.

## Contexte
Le 2026-12-20, suite au recadrage de A3 validé par Papa, les étapes 2 (vera) et 3 (serena) ont été re-signées sur la nouvelle empreinte `a98745b8…` (commit `7dc3d903`). La réécriture de l'étape 2 avait nettoyé l'étape 4 (build). Le code produit et les tests sont déjà livrés et verts sur cette branche ; ta seule mission est de vérifier que les tests passent et de permettre au harnais de re-signer l'étape 4 (`build`) sur l'empreinte `a98745b8…` sans modifier le code produit ni l'ISA.

## 1. Garde-fous de départ
Si la tête n'est pas `7dc3d903`, ou si `phase` n'est pas `verify`, ou si A1–A6 ne sont pas tous `[x]`, ou si step 3 (serena) dans `fullrun-carry.json` n'est pas `pass` avec `scope_fp` `a98745b8…` : ne rien modifier, écrire `{"status":"fail"}` dans `/tmp/task_done.md` avec la raison.

## 2. Interdits stricts
- **0 fichier de code produit modifié**, **0 test modifié**, **0 modification de `ISA.md`** (ne touche pas à `phase: verify`, aux cases `[x]`/`[ ]`, aux 4 signatures HUMAIN `ISC-1/2/3/20`, ni à `A1`–`A6`).
- Ne lance ni `verify`, ni `max`, ni `human-tick`. Ne merge pas. Pas de push sur `main`, pas de force-push, pas de `git push` (le harnais signe et pousse). Ne touche pas `.fullrun`.
- Aucun secret, jeton, adresse IP ou e-mail dans les logs ou le rapport.

## 3. Vérification mécanique (sorties brutes dans le compte rendu)
- Lance la suite de tests existante de fr-01 (`pytest` sur les tests d'ingestion, comme au run précédent : 82 tests attendus) et vérifie qu'elle passe à 100 % (0 fail).
- Vérifie `git status --short` (propre, 0 fichier modifié par toi) et `rg -n '^phase:' MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` (`phase: verify`).

## /tmp/task_done.md (dernier acte, une seule écriture, un seul `>`)
Première ligne exactement `{"status":"pass"}` (si tests 100 % verts et 0 diff) ou `{"status":"fail"}`, puis : SHA de départ, sortie brute de `pytest`, `git status --short`, ligne `phase:` de l'ISA. Interdit de finir sans ce fichier.