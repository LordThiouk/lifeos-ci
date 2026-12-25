# Antenly, catalogue de référence : build (Papa, 2026-12-25)

Dépôt antenly, branche produit `isa/reference-catalog-2026-12-25` (PR #103). ISA : `MEMORY/WORK/2026-11-02-reference-catalog/ISA.md`.
Plan signé : `PLAN-SERENA-2026-12-25.md`, même dossier. Lis d'abord les décisions du 2026-12-25 dans l'ISA : elles priment sur le plan.
Tête de départ : `2fafba8113f351f0a63fbf952d1a50eee3e5aece`. Étape **build seulement**. L'ISA déclare une seule feature, `F0`, qui porte les 14 critères ; les lots F1, F2, F3, F4 du plan se font
tous ici, dans cet ordre. N'ajoute pas de feature à l'ISA et ne modifie aucun intitulé de critère : les signatures deviendraient fausses.

## Qui fait quoi, l'un après l'autre
Chaque agent lit `git log` et `git diff main...HEAD`, continue ce qui est fait et ne refait rien. Si un lot précédent est incomplet, il le finit d'abord.
1. **Aditi Sharma (Designer)** : contrats d'interface de V2.4 et V3.4 seulement (`catalog/api.py`, `catalog/review_api.py`) : modèles d'entrée et de sortie, routes, codes 4xx et 422 qui nomment la cause. Le métier est injecté par une interface claire, sans logique factice ni réponse simulée. Aucun écran.
2. **Engineer** : F1 (V1.1 à V1.5) puis F2 (V2.1 à V2.4), routes branchées sur le vrai métier.
3. **Anvil** : F3 (V3.1 à V3.4), puis V4.1.
4. **Forge** : V4.2 et V4.3, puis relecture adverse de F1 à F4, corrections, suite complète et tableau final.

## Décisions de Papa à appliquer
- **Sources (ISC-12)** : `source_tier` vaut `prod_verified`, `discovery_metadata` ou `pilot_unverified`. Refus testé, en base et dans le code, de toute ingestion en production sans licence vérifiée et datée. MusicBrainz : dump statique CC0 seulement, jamais les données complémentaires sous CC BY-NC-SA, jamais le serveur. radio.sn : `discovery_metadata`. Deezer : `pilot_unverified` tant que sa licence n'est pas qualifiée. FMA : enregistre aussi la licence propre à **chaque titre** et sors le décompte par licence ; ne tranche rien.
- **Empreintes (ISC-6, ISC-11)** : format `ANTLIDX2`, via le moteur existant. `storage_cost` indexe réellement 1 h d'audio et extrapole à 3 000 000 de références avec une marge expliquée. L'audio réel est monté en lecture seule dans `CORPUS_DIR` (corpus privé, jamais copié dans le dépôt, aucun nom de fichier affiché). Sans 1 h d'audio réel, dis-le : une mesure sur son de synthèse se présente comme telle et ne prouve pas ISC-11.
- **Stockage Hugging Face** : export Parquet et `.idx` vers un dépôt privé. Le code refuse un dépôt public et tout fichier audio. Teste-le sans réseau. Ne crée aucun dépôt et n'envoie rien pendant ce build.
- **Fusions (ISC-7)** : approbation par `admin` ou `catalog_reviewer` seulement, tout autre rôle refusé ; réversible et journalisée à 100 %.
- **Métadonnées (ISC-10)** : JSON Schema versionné, 2 versions, ISRC, ISWC, DDEX et CWR dans un espace déclaré, clé inconnue en 422. `jsonschema` devient une dépendance d'exécution.
- **Identifiant de droits (ISC-14)** : à plat sur la référence, rendu sans jointure, correction tracée sans réécrire l'historique.
- **Couverture (ISC-5, ISC-13)** : `catalog_coverage` complet, `--corpus=capture-corpus-24h` et `--by-subpopulation` (mbalax, wolof). Papa n'a pas encore donné les seuils par sous-population : ils se lisent dans une configuration explicite. Seuil absent, sous-population absente, à 0 % ou sous son seuil : code de sortie non nul et message clair. **N'invente aucun seuil.**
- Rien n'est reporté en phase 2.

## Preuves
- Tests d'abord, dans les fichiers nommés par l'ISA (`api/tests/catalog/`). Vrai PostgreSQL quand le critère porte sur une contrainte SQL, un trigger ou une persistance. Base indisponible : le test est compté non prouvé, jamais remplacé par un faux.
- La migration `005` s'applique après 001 à 004 sur base vide, et sur une base qui contient déjà des lignes `reference` ; la sécurité par ligne de `002_rls.sql` couvre aussi les nouvelles tables.
- À chaque lot : `uv run ruff check`, `uv run pytest tests` (dossier `api`), sans casser les tests existants.
- Aucun téléchargement massif (FMA complet ou dump MusicBrainz). Les importeurs se testent sur de petits exemples créés à la main et marqués comme tels. Un petit exemple ne prouve jamais ISC-1, ISC-5 ni ISC-13.
- Seul Forge peut cocher, tout à la fin, après le dernier commit de code, avec `ISATool.ts tick --evidence` (commande et résultat réels). Au moindre doute, ne coche pas. ISC-1, ISC-5 et ISC-13 restent ouvertes tant que les données réelles manquent.

## Règles
- **Journaux publics** : chiffres agrégés seulement. Jamais de texte transcrit, d'identifiant de segment, de nom de fichier audio, d'URL de flux, de jeton, d'IP ni d'e-mail. Sorties bavardes dans `/tmp/*.log`.
- `ISA.md` uniquement par `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts`. Ne touche ni `fullrun-carry.json`, ni `.fullrun`, ni `models.txt`, ni `tools/annotation-clips`, ni `tools/engine-bench`, ni la segmentation (`fr-04`, PR #100), ni `fr-01`.
- `phase` ne passe jamais à `learn` ni à `complete`.
- Dépendances MIT, Apache-2.0 ou BSD seulement, licence lue et citée. Zéro GPL/AGPL, zéro code concurrent.
- Jamais `git reset` vers un ancien commit, `commit --amend`, `rebase` ni `stash` : une sauvegarde automatique committe pendant ton travail. Petits commits, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
- Pas de merge, pas de push (le harnais pousse), aucun workflow lancé. Aucun verify, aucun max.
- Une commande muette 360 s te fait couper : calcul long en arrière-plan avec une ligne de progression par minute. Garde 10 minutes pour committer et conclure.
- Aucun audio, secret, cache ni binaire suivi par git.

## Dernier acte
`/tmp/task_done.md`, écrit une seule fois. Première ligne exactement `{"status":"pass"}` si ta part est faite, sinon `{"status":"fail"}`. Ensuite : SHA, état de F1 à F4, tests passés, échoués et sautés, prouvé et non prouvé séparés, données externes manquantes.
