# Correctif générique : faire signer l'étape 1 (completeness_pre) par isa-pipeline.yml quand elle manque

Dépôt : LordThiouk/lifeos-ci — branche de travail : `fix/isa-pipeline-sign-step1` (déjà créée depuis main).
Ne jamais pousser sur `main`/`master`, ne jamais merger. Travaille uniquement dans ce dépôt (et lis `lifeos/` en référence sans le modifier).

## Contraintes absolues
- Correctif **100 % générique** : aucun nom de produit, aucun nom de dépôt codé en dur, aucun chemin métier, aucun identifiant d'ISC ou de feature codé en dur, ni dans le code ni dans les tests. La logique ne dépend que des chemins fournis au workflow (ISA, branche cible) et de `fullrun-carry.json` voisin de l'ISA.
- N'exécute **pas** `git push` ni `git merge` (le workflow gère le commit, le push et la PR). Committe seulement ton travail validé sur la branche courante si on te le demande, sinon laisse le workflow committer.

## Problème
- `.github/workflows/isa-pipeline.yml` démarre à `vera` (étape 2 du FullRun) et ne signe que l'étape 2 via `opencode/sign-vera-carry.mjs`. Il n'a aucune brique `completeness_pre`. La signature de l'étape 1 n'est produite que par le workflow séparé `.github/workflows/fr-completeness-pre.yml`, qui lance `CheckCompleteness` puis `opencode/sign-completeness-pre.mjs`.
- Quand une ISA est neuve (pas encore de `fullrun-carry.json`), ou quand l'ancien carry ne peut pas être vérifié (par ex. son commit d'export n'est pas un ancêtre de HEAD, donc `loadVerified` le rejette), `sign-vera-carry.mjs` repart d'un carry vide et n'écrit que l'étape 2.
- Ensuite, quand `isa-pipeline.yml` enchaîne automatiquement sur `serena` (étape 3), `proveStart` (LifeOS `FullRunCarry.ts`) exige les étapes 1 **et** 2 signées : le préflight échoue aussitôt avec `code=2` (porte `completeness_pre`).

## Correctif attendu
1. Faire en sorte que `isa-pipeline.yml` (et/ou son étape `vera` / une étape mécanique avant `vera`) garantisse que l'étape 1 (`completeness_pre`) est évaluée et signée quand elle manque, en réutilisant la logique existante de `fr-completeness-pre.yml` : `CheckCompleteness` déterministe puis `opencode/sign-completeness-pre.mjs`.
2. Si l'étape 1 est déjà signée et valide dans un carry vérifiable, la conserver telle quelle (pas de réécriture inutile, pas de nouveau commit si rien ne change). Les autres étapes déjà signées et valides doivent être préservées : la signature de l'étape 1 ne doit pas effacer l'étape 2 ni les suivantes, et la signature de l'étape 2 ne doit pas effacer l'étape 1.
3. Si `CheckCompleteness` échoue lui-même (exit non nul), l'étape 1 n'est pas signée et le pipeline s'arrête proprement avec un message d'erreur clair, sans enchaîner.
4. Garder la compatibilité complète avec LifeOS (`FullRunCarry.ts` / `ISATool.ts`, format et HMAC du carry inchangés côté lifeos-ci) et avec les workflows et tests existants de lifeos-ci (`isa-pipeline.yml`, `fr-completeness-pre.yml`, `_agent-run.yml`, `sign-vera-carry.mjs`).
5. Ajouter ou mettre à jour des tests unitaires / de workflow génériques couvrant au minimum :
   - carry neuf (absent) : après `vera`, les étapes 1 et 2 sont signées et le préflight de `serena` passe ;
   - carry périmé / non vérifiable (commit d'export non ancêtre de HEAD) : l'étape 1 est réévaluée et signée, et le préflight de `serena` passe ;
   - carry existant valide avec l'étape 1 déjà signée : rien n'est cassé ni effacé, comportement inchangé ;
   - `CheckCompleteness` en échec : étape 1 non signée, arrêt propre.
   Utilise des ISA et des noms de fichiers inventés pour les tests.

## Vérification
Exécute la suite de tests existante de lifeos-ci (par ex. `bash opencode/tests/run-all.sh`) ainsi que les nouveaux tests, et vérifie que tout passe. Colle la sortie brute dans le résumé avant de terminer.

## Résumé attendu
Liste des fichiers modifiés, diff du correctif, sortie brute des tests, et explication courte de l'endroit où l'étape 1 est désormais signée.
