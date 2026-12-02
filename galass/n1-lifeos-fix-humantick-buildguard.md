# Fix lifeos — buildGuard doit exempter les claims human-tick signées

Travaille UNIQUEMENT dans `lifeos/` (lifeos_write=true). Ne touche à RIEN dans `target/` (ce dépôt/branche n'est qu'un hôte technique pour ce job, aucun rapport avec le fix). Crée une branche dédiée via le mécanisme normal du workflow (il committe et ouvre la PR lui-même, ne pousse jamais toi-même, jamais de merge, jamais touché à `main`).

## Bug confirmé par Papa (lecture directe du code faite, diagnostic exact)

1. `ISATool.ts` (`human-tick`, fonction autour de la L96/171) écrit une ligne de preuve `- ISC-N: HUMAIN — <evidence> (par <by>, <at>) [human-sig:hmac-sha256:<64hex>]` — **sans `[@sha]`**.
2. `LIFEOS/TOOLS/FullRunBuildGuard.ts`, fonction `buildGuard()` : dès qu'une ISA a au moins une preuve ancrée ailleurs (`anchored()`/`anchoredEver()` → mode `strict`), CHAQUE ISC cochée (`checkedIscIds`) doit avoir un `[@sha]` sur sa ligne de preuve (`proofSha`), sinon elle va dans `unanchored` → `buildGuard` échoue avec `reason: "stale"`. Les claims `HUMAIN` n'ont jamais de `[@sha]` : bloqué À VIE dès qu'un `human-tick` existe.
3. `LIFEOS/TOOLS/FullRunCarry.ts`, `proveStart()` : `buildGuard()` n'est appelé que si `i >= 4` (donc jamais pour `build-sign`, l'étape 4 elle-même, seulement à partir de `verify`). Résultat observé en production : `build-sign` signe l'étape 4 avec succès, puis `verify` redescend aussitôt à `build (proof)` avec code 2, sans jamais pouvoir avancer.
4. `LIFEOS/TOOLS/FullRunPreflight.ts` : le résumé affiché par défaut sur `stderr` (sans `--details`) ne donne que des compteurs (`claims hors périmètre gelé`, `claims ouvertes à cocher`, `marqueurs inopérants`, `codes`) — jamais le détail `buildGuard` (`reason`/`detail`), qui n'apparaît qu'avec `--details`. Pour un diagnostic rapide, le code=2 devrait aussi afficher un résumé (compteurs seulement, sans IDs de claims ni chemins) du détail `buildGuard` quand il est la cause.

Ce bug touche actuellement 3 ISA en production (`Galass_backend`, `Galass_Rider`, `Galass_Driver`, dossiers `MEMORY/WORK/2026-11-22-galass-*-lot-client/`), chacune avec au moins une claim `ISC-50` en `human-tick`, et va toucher Rider MS ensuite. Zéro bricolage côté ISA ou carry en attendant : le fix doit être dans le code de `lifeos`.

## Important — déjà repéré en lisant le code, à utiliser
`LIFEOS/TOOLS/IsaFeatures.ts` a DÉJÀ un mécanisme équivalent pour un autre usage (exclure les claims `[scope:human — raison]`/`[scope:phase-2]`/`[scope:deferred]` du comptage `CheckCompleteness`) : `parseScopeTag()`, `countBuildScopeLines()`, `buildScopeCriteria()`. Regarde-le AVANT de coder — il donne déjà la logique pour repérer qu'une claim porte `[scope:human — raison]` (sur sa propre ligne `- [x] ISC-N ... [scope:human — raison]`, ou dans le titre `###` de son bloc). Réutilise `parseScopeTag` si possible plutôt que de ré-écrire une regex équivalente.

## Risque d'import circulaire — à éviter explicitement
`ISATool.ts` importe déjà `headShort` depuis `FullRunBuildGuard.ts`. Si `FullRunBuildGuard.ts` a besoin de fonctions définies dans `ISATool.ts` (`humanKeyFromEnv`, `verifyHumanTick`, `HumanTickPayload`, `humanSig`, `isHumanScoped`), NE PAS importer `ISATool.ts` depuis `FullRunBuildGuard.ts` (cycle direct A↔B). Extraire ces éléments (`HumanTickPayload`, `humanSig`, `humanKeyFromEnv`, `verifyHumanTick`, `isHumanScoped`, la regex de la ligne human-tick) dans un nouveau petit module neutre, par ex. `LIFEOS/TOOLS/HumanTick.ts`, importé à la fois par `ISATool.ts` (qui les ré-exporte ou les utilise directement, en remplaçant ses définitions locales) et par `FullRunBuildGuard.ts`. Vérifie qu'aucun cycle ne subsiste (`ISATool.ts` → `HumanTick.ts`, `FullRunBuildGuard.ts` → `HumanTick.ts`, jamais l'inverse).

## À faire précisément

1. **`LIFEOS/TOOLS/HumanTick.ts` (nouveau fichier)** : déplacer depuis `ISATool.ts` : l'interface `HumanTickPayload`, `humanSig()`, `humanKeyFromEnv()`, `isHumanScoped()`, la regex de ligne `HUMAN_LINE_RE`/équivalent, `verifyHumanTick()`. Garder `ISATool.ts` fonctionnellement identique (il importe depuis `HumanTick.ts` au lieu de définir localement ; comportement et CLI inchangés, tests existants doivent encore passer).

2. **`LIFEOS/TOOLS/FullRunBuildGuard.ts`, fonction `buildGuard()`** : pour chaque `id` de `checkedIds` dont `proofSha(isaText, id)` est `null` (donc normalement poussé dans `unanchored` en mode strict) :
   - Vérifier si cette claim est `[scope:human]` (via `parseScopeTag` sur sa ligne `- [x] ...` dans la section critères, ou sur le titre de son bloc `###` englobant — réutiliser `IsaFeatures.ts` si possible, sinon une logique équivalente minimale).
   - Si oui, chercher la ligne de preuve correspondante au format exact `^- <id>: HUMAIN — (.+) \(par ([^,()\[\]\n]{1,60}), (\d{4}-\d{2}-\d{2}T[0-9:.]+Z)\) \[human-sig:(hmac-sha256:[0-9a-f]{64})\]\s*$` (regex identique à celle d'`ISATool.ts`/`HumanTick.ts`, ne pas la dupliquer avec des variations).
   - Si la ligne existe et que `ISA_STAMP_KEY` est présent dans `process.env` (via `humanKeyFromEnv()` de `HumanTick.ts`) : valider la signature avec `verifyHumanTick()` (ou équivalent) ; exempter UNIQUEMENT si la signature est VALIDE.
   - **Correction Papa (02/12) : la clé ABSENTE n'exempte JAMAIS.** Si la ligne existe au bon format mais que `ISA_STAMP_KEY` n'est pas disponible dans l'environnement (lecture seule / contexte sans secret), la signature ne peut pas être vérifiée : la claim reste dans `unanchored`, comme si elle n'avait pas de `[@sha]` — fail-closed dans tous les cas où la validité ne peut pas être prouvée, clé absente ou signature invalide.
   - Si pas `[scope:human]`, ou pas de ligne HUMAIN correspondante, ou signature invalide, ou clé absente : comportement inchangé (reste dans `unanchored`).
   - `detail`/`reason` du résultat : ne pas lister les claims exemptées comme un problème (elles ne doivent plus apparaître dans la liste `unanchored`/`stale` une fois exemptées correctement).

3. **`LIFEOS/TOOLS/FullRunCarry.ts`** : empêcher qu'un `build-sign` (signature de l'étape 4) puisse réussir si `buildGuard()` échouerait immédiatement après pour `verify`. Concrètement : dans le chemin qui signe/exporte l'étape 4 (`exportCarry` ou équivalent, à localiser dans le fichier), appeler `buildGuard(isaPath, isaText, checkedIscIds(isaText))` AVANT de signer l'étape 4, et refuser la signature (erreur claire, même format que le refus actuel de `verify`) si `buildGuard` échoue. Ne change pas le comportement de `proveStart` pour `i < 4` (vera/serena restent inchangés). Le but : `build-sign` ne doit plus jamais pouvoir produire un carry étape 4 qui sera refusé juste après par `verify`.

4. **`LIFEOS/TOOLS/FullRunPreflight.ts`** : quand le code de sortie `2` est déclenché À CAUSE de `buildGuard` (la porte "build (proof)"), afficher sur `stderr`, dans le résumé par défaut (sans attendre `--details`), une ligne supplémentaire avec des COMPTEURS seulement (jamais d'ID de claim, jamais de chemin), par ex. `[preflight] garde du build : N sans [@sha], M périmées`. Ne change rien pour les autres codes (3,4,5,64) ni pour le format `--details` existant.

5. **Tests unitaires** (ajouter, ne pas supprimer les existants) :
   - `HumanTick.ts` (ou test existant déplacé) : `verifyHumanTick` toujours correct après extraction.
   - `FullRunBuildGuard.test.ts` (créer si absent, ou étendre l'existant) :
     a. une claim `[scope:human]` avec ligne `HUMAIN — ... [human-sig:...]` valide (clé dispo) → `buildGuard` PASS même sans `[@sha]`.
     b. la même claim mais SANS la clé dans l'environnement → `buildGuard` reste BLOQUÉ (fail-closed : clé absente = pas de preuve de validité, jamais d'exemption).
     c. une claim SANS `[scope:human]` mais avec une ligne de preuve qui ressemble par coïncidence au format HUMAIN → toujours bloquée (pas d'exemption).
     d. une claim `[scope:human]` avec une signature invalide ET la clé disponible → toujours bloquée (fail-closed, même raison que (b)).
   - `FullRunCarry.test.ts` : `build-sign`/export étape 4 refuse si `buildGuard` échoue (même scénario qu'avant le fix aurait laissé passer).
   - `FullRunPreflight.test.ts` : sortie `stderr` par défaut contient le résumé de compteurs quand le code 2 vient de `buildGuard`.
   - Lancer TOUTE la suite existante (`bun test` à la racine du repo `lifeos`, ou le sous-dossier pertinent) et confirmer qu'elle passe en entier (pas seulement les nouveaux tests).

## Interdit
Aucun secret affiché. Jamais de push direct (le workflow s'en charge). Jamais de merge. Ne touche à AUCUN autre fichier que ceux listés ci-dessus (et leurs fichiers de test associés). Ne modifie pas `ISA.md` d'aucun dépôt (on n'est pas dans un contexte ISA ici). Timeout/quota → STOP proprement, documente l'état exact.

## Rapport
`/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis : liste des fichiers modifiés/créés, résumé des changements par fichier, résultat complet de `bun test` (nombre de tests passés/échoués), et toute limite rencontrée. PROUVÉ (commandes exécutées, sorties lues) vs INTERPRÉTÉ. Mentionne explicitement si tu as dû dévier du plan ci-dessus et pourquoi.
