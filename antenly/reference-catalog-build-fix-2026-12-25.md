# Antenly, catalogue de référence : build de correction (Papa, 2026-12-25)

Dépôt antenly, branche produit `isa/reference-catalog-2026-12-25` (PR #103). ISA : `MEMORY/WORK/2026-11-02-reference-catalog/ISA.md`, feature unique `F0`.
Tête de départ : `21a037a47c50eaf1cf1b65eec589d45c1cdaa0b3`. Étape **build seulement**. Le code de F1 à F4 existe : on corrige, on ne réécrit pas.
Tu es en **écriture** : crée et modifie les fichiers de ton lot. Ce n'est pas une tâche de vérification. N'ajoute pas de feature à l'ISA et ne modifie aucun intitulé de critère.

## Constat de relecture : cinq preuves trop faibles
- ISC-6 : le dépôt accepte n'importe quels octets comme empreinte (le test passe avec `b"index"`).
- ISC-7 : aucun compte ne peut porter le rôle `catalog_reviewer` ; seul `admin` approuve en pratique.
- ISC-8 : la dédup compare un SHA-256, donc un même titre réencodé passe pour nouveau.
- ISC-8 et ISC-14 : `detection_rows_for_diffusions` et `detection_with_flat_rights` ne sont appelées par aucun code produit ; les détections des tests sont fabriquées.
- ISC-12 : la source `fma` est acceptée en bloc, sans regarder la licence de chaque titre. Aucun importeur n'existe.

## Décisions de Papa du 2026-12-25 (elles priment)
1. **Stockage** : titres radio réels indexés en entier ; amorçage d'échelle FMA avec `fma_large` (extraits de 30 s). Sur Hugging Face privé : index et métadonnées seulement, jamais d'audio, total sous 100 Go.
2. **Licences FMA** : filtre titre par titre ; toute licence non commerciale (NC) est refusée en production. Le même importeur sert à MTG-Jamendo en complément.
3. Corriger les cinq points ci-dessus.

## Faits vérifiés, à respecter
- `fma_large` : 106 574 extraits de 30 s, environ 93 Gio d'audio. L'importeur traite par lots, calcule l'empreinte, puis efface l'audio du lot. Les 25 Go visés concernent l'index.
- MTG-Jamendo : son README réserve le jeu à la recherche non commerciale et exige un accord écrit de Jamendo pour un usage commercial, quelle que soit la licence du titre ; ses métadonnées sont CC BY-NC-SA. La source est donc semée en `pilot_unverified`, sans date de licence : l'importeur existe et filtre, mais l'ingestion en production reste **refusée et testée** tant que Papa n'a pas cet accord.

## Qui fait quoi, l'un après l'autre
Chaque agent lit `git log` et `git diff 21a037a4...HEAD`, continue ce qui est fait, finit d'abord un lot précédent incomplet.

**1. Aditi Sharma (Designer)** : contrats HTTP seulement, aucun écran, aucune logique factice. Réponse de dépôt quand un doublon acoustique est trouvé (proposition de fusion, référence existante, score), causes 4xx pour une empreinte mal formée et pour une licence de titre refusée.

**2. Engineer**
- D'abord l'ISA, par `ISATool.ts` : ajoute les décisions ci-dessus dans `Decisions`, puis `untick` ISC-6, ISC-7, ISC-8, ISC-12 et ISC-14 avec la raison du constat. Avant tout code.
- **ISC-6** : validation stricte de `ANTLIDX2` au dépôt, d'après `engine/crates/antenly-core/src/index.rs` : signature, en-tête, longueurs, une seule référence, au moins une empreinte utile. Refus nommé pour octets quelconques, fichier tronqué, octets en trop, index vide. Les tests utilisent de vrais index produits par le moteur, plus aucun `b"index"`.
- **ISC-7** : `catalog_reviewer` devient un rôle attribuable de bout en bout (enum `Role`, libellé français, politique au moindre privilège, contrainte SQL, émission de jeton). Il lit le catalogue et approuve fusions et corrections de droits, rien d'autre : ni gestion d'utilisateurs, ni export, ni audit. Ne réécris pas `001_init.sql` : étends la contrainte dans la migration `005`, pas encore livrée. Adapte `test_role_codes.py` à cinq rôles sans affaiblir ses autres contrôles. Test HTTP avec un vrai jeton `catalog_reviewer`.

**3. Anvil**
- **ISC-8, réencodage** : à l'ingestion, après le contrôle SHA-256, cherche l'audio dans l'index avec le moteur existant. Une correspondance crée une **proposition de fusion sous revue** ; le candidat reste `pending_merge`, jamais actif et jamais fusionné tout seul. Preuve avec le vrai moteur : un même audio réencodé (MP3 64 kbps, Opus 24 kbps, volume changé, début décalé) est reconnu ; des audios différents ne le sont pas. Le seuil est mesuré sur notre banc et publié avec ses faux positifs et ses oublis, jamais inventé.
- **ISC-8 et ISC-14, branchement réel** : un module produit prend la sortie JSON réelle du moteur `antenly`, résout la référence active (en suivant les fusions), copie `rights_identifier` à plat, puis écrit dans la table ClickHouse `detection`. Une diffusion donne une seule ligne, même rejouée. Référence inconnue ou inactive : aucune ligne, cause nommée. Preuve de bout en bout : audio, index, moteur, écriture, relecture en base, sur 1 000 diffusions, puis correction de droits sans réécrire les anciennes lignes. ClickHouse réel s'il est disponible sur le runner ; sinon dis-le et laisse le critère ouvert. Le flux direct, la latence et le rappel restent dans l'ISA FR-02 : n'y touche pas.

**4. Forge**
- **Importeurs (ISC-1, ISC-12)** : un socle commun et trois sources. FMA : `fma_large` et ses métadonnées, licence lue pour chaque titre. MusicBrainz : dump statique CC0 seulement, pour fiches, ISRC, artistes et ISWC ; il n'apporte pas d'audio, donc il enrichit des références existantes et ne crée aucune œuvre sans empreinte. MTG-Jamendo : même socle, bloqué comme dit plus haut.
- Filtre de licence dans le code **et** en base : NC refusé ; licence absente, inconnue ou ambiguë refusée ; ND compté à part. Rapport agrégé : lus, acceptés, refusés par motif, décompte par licence.
- Reprise après coupure sans doublon, lots bornés, espace disque contrôlé, simulation à blanc (`--dry-run`), refus d'export au-delà de 100 Go.
- `storage_cost` : ajoute la mesure pour des extraits de 30 s, et publie séparément titres complets et extraits, avec la taille totale pour 106 574 extraits.
- Ensuite : relecture adverse de tout le lot, corrections, suite complète. Puis, après le dernier commit de code, `ISATool.ts tick --evidence` pour chaque critère réellement prouvé, y compris ceux dont la preuve porte un ancien SHA. Commande et résultat réels. Au moindre doute, ne coche pas. ISC-1, ISC-5 et ISC-13 restent ouvertes sans données réelles.

## Preuves
- Tests d'abord. Vrai PostgreSQL et vrai moteur Rust. Un service absent se dit, il ne se remplace pas par un faux.
- La migration `005` s'applique après 001 à 004 sur base vide et sur base contenant déjà des utilisateurs et des références.
- À chaque lot, dans `api` : `uv run ruff check src tests`, `uv run pytest tests`. Si tu touches au moteur : `cargo test`. Évite d'y toucher ; ne change jamais le format `ANTLIDX2`.
- L'audio réel est monté en lecture seule dans `CORPUS_DIR` : jamais copié dans le dépôt, aucun nom de fichier affiché.
- **Aucun téléchargement** de FMA, MusicBrainz ou MTG-Jamendo, aucun envoi vers Hugging Face, aucun dépôt créé pendant ce build. Petits exemples faits main, marqués comme tels : ils ne prouvent pas ISC-1.

## Règles
- **Journaux publics** : chiffres agrégés seulement. Jamais de titre transcrit, d'identifiant de segment, de nom de fichier audio, d'URL de flux, de jeton, d'IP ni d'e-mail. Sorties bavardes dans `/tmp/*.log`.
- `ISA.md` uniquement par `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts`. Ne touche ni `fullrun-carry.json`, ni `.fullrun`, ni `models.txt`, ni `tools/annotation-clips`, ni `tools/engine-bench`, ni la segmentation (`fr-04`, PR #100), ni `fr-01`.
- `phase` ne passe jamais à `learn` ni à `complete`.
- Dépendances MIT, Apache-2.0 ou BSD seulement, licence lue et citée. Zéro GPL/AGPL, zéro code concurrent.
- Jamais `git reset` vers un ancien commit, `commit --amend`, `rebase` ni `stash` : une sauvegarde automatique committe pendant ton travail. Petits commits, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
- Pas de merge, pas de push (le harnais pousse), aucun workflow lancé. Aucun verify, aucun max.
- Une commande muette 360 s te fait couper : calcul long en arrière-plan avec une ligne de progression par minute. Écris tes fichiers tôt et committe souvent : un quota peut t'arrêter à tout moment. Garde 10 minutes pour conclure.
- Aucun audio, secret, cache ni binaire suivi par git.

## Dernier acte
`/tmp/task_done.md`, écrit une seule fois. Première ligne exactement `{"status":"pass"}` si ta part est faite, sinon `{"status":"fail"}`. Ensuite : SHA, état de chacun des cinq points, tests passés, échoués et sautés, prouvé et non prouvé séparés, données externes manquantes.
