# Fix lifeos — buildGuard() ne doit plus périmer toute l'ISA sur un commit hors périmètre

Travaille UNIQUEMENT dans `lifeos/` (lifeos_write=true). Ne touche à RIEN dans `target/` (ce dépôt/branche n'est qu'un hôte technique pour ce job). Crée une branche dédiée via le mécanisme normal du workflow (il committe et ouvre la PR lui-même, ne pousse jamais toi-même, jamais de merge, jamais touché à `main`).

## Bug confirmé par Papa (diagnostic fait directement sur le code, lecture + exécution)

`LIFEOS/TOOLS/FullRunBuildGuard.ts`, fonction `codeChangedSince(root, sha, exclude)` : elle lance `git log <sha>..HEAD -- . <exclude>` sur **tout le dépôt** (exclusions actuelles : `MEMORY/`, `.fullrun/`, `.archive/`, `.claude/`, plus le fichier ISA lui-même et son `fullrun-carry.json`). Dans `buildGuard()`, ce test tourne pour **chaque ISC cochée** (`checkedIds`), sans distinction de feature. Résultat observé en reproduisant deux commits réels de `Galass_Driver` (`integration/driver-ms-lot-20261129`) :
- commit `b7613268` (signature carry build) : `buildGuard` → `{ ok: true }`, 0 preuve périmée sur 27 ISC cochées.
- commit suivant `596e51a6` (ajout d'un seul fichier `test/artifacts/isc23/isc-23-always-location-ios-papa.png`, aucun autre changement) : `buildGuard` → `reason: "stale"`, **les 27 ISC cochées** basculent périmées d'un coup — alors que ce fichier ne concerne qu'ISC-23.

C'est le mécanisme de signature qui est trop large : une preuve devrait périmer seulement si le code **de sa propre feature** a changé depuis sa signature, pas n'importe quel fichier du dépôt.

## Déjà repéré en lisant le code, à réutiliser

`LIFEOS/TOOLS/IsaFeatures.ts` a déjà tout le nécessaire pour parser le découpage en features d'une ISA (sections `## Features` / `### F<n> · nom`, convention déjà utilisée par toutes les ISA Galass en production) :
- `listFeatureBlocks(content)` → liste `{ id: "F0"|"F1"|..., name, body }` (le corps texte du bloc, avec ses lignes `- [x] ISC-N: ... [app: ... · classe: ... · preuve: ...]`).
- `listFeatureClaimIds(content, featureId)` → IDs des ISC d'une feature donnée.
- `extractFeatureBlock(content, featureId)` → le bloc d'une feature précise.

Regarde ce fichier AVANT de coder. Réutilise ces fonctions plutôt que de ré-écrire une regex équivalente pour parser `## Features`. Une ISA sans section `## Features` du tout (ancien format, ou fixtures de test existantes qui n'ont qu'un `## Criteria` minimal) doit garder le comportement ACTUEL (périmètre global, comme aujourd'hui) — ne casse pas les tests existants de `FullRunBuildGuard.test.ts` sans raison impérieuse ; si tu dois changer leurs attentes, justifie précisément pourquoi dans le rapport.

## Conception attendue (deux niveaux de périmètre, pas un seul)

Pour chaque ISC cochée et ancrée (`proofSha(isaText, id)` non nul), au lieu de comparer `[@sha]..HEAD` sur tout le dépôt, détermine un **périmètre de fichiers** propre à cette ISC, puis ne regarde que les changements dans ce périmètre depuis le sha ancré :

1. **Périmètre de la feature** (niveau principal) : pour l'ISC donnée, trouve sa feature via `listFeatureBlocks`/un parcours équivalent (quelle feature contient cette ISC dans sa liste de claims). Construis le périmètre de fichiers de la feature à partir des chemins de fichiers réellement cités dans les lignes de preuve (`## Verification`, la même zone que lit déjà `proofSha`) de TOUTES les ISC de cette feature — extraction de chemins (tokens contenant `/` et une extension plausible : `.dart`, `.ts`, `.js`, `.php`, `.py`, `.yml`, `.yaml`, etc., en ignorant les noms d'outils comme `flutter`, `test`, `git`, `grep`). Un changement de code dans n'importe lequel de ces chemins (ou leur dossier, raisonnablement — à toi de choisir une granularité simple et défendable, dossier ou fichier exact) périme TOUTES les ISC ancrées de cette feature.
2. **Périmètre propre à l'ISC** (niveau additionnel, plus fin) : en plus du périmètre de feature, le dossier conventionnel `test/artifacts/<slug>/` où `<slug>` est l'identifiant de CETTE ISC précise en minuscules sans tiret ni point (`ISC-23` → `isc23`, `ISC-23.1` → `isc231` — slug exact par ISC, PAS par famille/parent : `isc23` et `isc231` doivent être deux dossiers distincts, qui ne se chevauchent pas). Si un nouveau fichier apparaît sous `test/artifacts/isc23/` depuis le sha ancré, ça périme ISC-23 (et seulement ISC-23 — pas ISC-23.1, pas les autres ISC de F1), même si `test/artifacts/isc23/` lui-même n'était pas encore cité dans la ligne de preuve existante.
3. **Fail-closed (point c de Papa)** : si tu ne peux pas déterminer la feature de l'ISC (pas de section `## Features`, ISC absente de tous les blocs), ou si le périmètre de fichiers extrait est vide ET qu'aucun dossier `test/artifacts/<slug>/` n'existe, NE JAMAIS considérer que « pas de périmètre = jamais périmé ». Dans ce cas, reviens au comportement actuel (périmètre global = tout le dépôt) pour cette ISC précisément — jamais une exemption silencieuse qui la rendrait increvable.
4. Les fichiers de preuve (`test/artifacts/**`) d'une AUTRE ISC ou d'une autre feature ne doivent jamais faire périmer une ISC qui n'est pas la leur (point b de Papa) — géré naturellement par la granularité par slug exact du point 2, à condition de bien vérifier qu'aucun fallback trop large (ex. « tout `test/artifacts/` compte pour toutes les features ») ne réapparaisse.

L'implémentation précise (regex d'extraction des chemins, granularité dossier vs fichier, structure interne) est à ta main — les trois tests ci-dessous sont les critères d'acceptation, pas une spec ligne à ligne.

## Tests obligatoires (à écrire, dans `FullRunBuildGuard.test.ts` ou un fichier dédié `FullRunBuildGuardFeatureScope.test.ts`)

1. **Reproduction du cas réel Driver** (fixture git locale construite dans le test, PAS de clonage réseau de `Galass_Driver` — reproduis la structure minimale : une ISA avec `## Features` contenant au moins `### F1 · ...` avec `ISC-23` et `ISC-23.1` toutes deux cochées et ancrées au même `[@sha]`, section `## Verification` avec la ligne de preuve d'ISC-23 citant `test/presentation/permissions/always_location_flow_test.dart` et celle d'ISC-23.1 citant `test/presentation/permissions/always_location_denied_test.dart`). Commit initial = équivalent de `b7613268` → `buildGuard` doit donner `{ ok: true }`. Puis commit un nouveau fichier `test/artifacts/isc23/proof.png` SEUL (équivalent de `596e51a6`) → `buildGuard` doit donner `reason: "stale"` avec **seulement `ISC-23`** dans la liste (`ISC-23.1` ne doit PAS y être, ni aucune autre ISC d'une autre feature si tu en ajoutes dans la fixture).
2. **Isolation par feature** : fixture avec au moins deux features (`F1`, `F2`), chacune avec au moins une ISC ancrée citant des chemins différents dans sa preuve. Un commit qui modifie un fichier du périmètre de F2 (code réel, pas un fichier `test/artifacts/`) doit périmer les ISC de F2 et laisser F1 intactes (`ok: true` si on ne regarde que les ISC de F1, ou en tout cas F1 absente de la liste `stale`).
3. **Périmètre introuvable → périmé (fail-closed)** : une ISC ancrée dont la feature ou le périmètre de fichiers ne peut pas être déterminé (ex. ISA sans section `## Features`, ou ISC absente de tous les blocs) doit redevenir périmée dès qu'un changement de code existe n'importe où dans le dépôt depuis son sha — comportement actuel conservé pour ce cas, jamais une exemption.

Lance la suite COMPLÈTE existante (`bun test` à la racine du repo) et compare au comportement de `main` (même nombre de tests, pas de régression sur les tests déjà là sauf celles que tu justifies explicitement).

## Interdit

Aucun secret affiché. Jamais de push direct toi-même (le workflow s'en charge). Jamais de merge, jamais touché à `main`. Ne touche à AUCUNE ISA d'aucun dépôt Galass (ce job ne doit rien cocher, rien re-signer, rien committer hors de `lifeos/`). Ne modifie pas la signature publique de `buildGuard(isaPath, isaText, checkedIds)` utilisée ailleurs (`ISATool.ts` importe déjà `headShort` depuis ce fichier — vérifie qu'aucun import existant ne casse). Timeout/quota → STOP proprement, documente l'état exact dans le rapport.

## Rapport

`/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis : fichiers modifiés/créés, résumé de la conception retenue (comment le périmètre de feature et le périmètre par ISC sont calculés), résultat complet de `bun test` (nombre de tests passés/échoués, comparé à `main`), résultat explicite des 3 tests obligatoires un par un, et toute limite rencontrée. PROUVÉ (commandes exécutées, sorties lues) vs INTERPRÉTÉ. Mentionne explicitement si tu as dû dévier du plan ci-dessus et pourquoi.
