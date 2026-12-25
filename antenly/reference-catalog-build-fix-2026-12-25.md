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

## Ajout du 2026-12-25 à 04:08 : dix défauts d'audit (OK de Papa, règles de gestion validées à 04:11)
Chaque défaut a été reproduit sur `21a037a4`. **Anvil prend les points 3 et 7, Forge les points 1, 2, 4, 5, 6, 8, 9 et 10**, en plus de leur lot. Pour chacun : un test qui échoue avant et passe après. Regarde d'abord si un agent précédent l'a déjà corrigé.
Les règles de gestion ci-dessous s'inscrivent dans `Decisions` de l'ISA par `ISATool.ts append`, sans changer aucun intitulé de critère.

**Anvil**
- **Point 3, fusion rejetée.** Aujourd'hui le candidat reste `pending_merge` pour toujours et son redépôt échoue sur l'ISRC. Attendu, selon le cas :
  - correspondance acoustique (SHA différents) : le rejet rend le candidat `active` comme œuvre distincte, et la même paire n'est plus reproposée ;
  - audio strictement identique (même SHA) : jamais deux références actives (ISC-8). Le candidat passe dans un état final `rejected`, consultable par le réviseur, et son ISRC est libéré ; un redépôt donne une réponse claire, sans nouveau candidat ni nouvelle proposition.
  Même contrôle après une fusion approuvée puis un redépôt, et après une annulation de fusion : aucun état sans issue. Tout est journalisé.
- **Point 7, données perdues.** À l'approbation, ISRC, ISWC, UPC et identifiant de droits absents de la cible sont repris de la source ; une valeur différente déjà présente n'est jamais écrasée : le conflit est montré au réviseur et journalisé. L'annulation remet l'état d'avant. Au redépôt du même audio, une nouvelle provenance vérifiée s'ajoute à la référence du client au lieu d'être ignorée ; un `client_field` différent donne un 409 qui nomme le champ.

**Forge**
- **Point 1, vrai rôle SQL.** Sous `antenly_tenant`, tout dépôt échoue (`permission denied for table fingerprint`). Donne les droits nécessaires dans `005`, avec sécurité par ligne sur `fingerprint` via le tenant de sa référence ; ne réécris pas `002`. Les tests du service et des routes tournent sous `antenly_tenant` ; le superutilisateur ne sert qu'à préparer la base. Hors développement, le service refuse de démarrer avec un rôle superutilisateur ou `BYPASSRLS`, et le dit clairement.
- **Point 2, taille.** Un titre de 4 minutes pèse environ 1,86 Mo d'index, soit 2,5 Mo en base64 ; la limite de 1 Mio répond 413. Relève la limite pour la **seule route de dépôt**, pour accepter un titre de 10 minutes, avec un plafond mesuré et justifié. Les autres routes gardent 1 Mio. Teste avec un vrai index du moteur, et un 413 au-delà du plafond.
- **Point 4, catalogue commun.** Rien ne permet d'écrire une œuvre commune (`tenant_id` nul). Les importeurs écrivent dans le catalogue commun par le rôle `antenly_platform`, en ligne de commande, jamais par une route client. Mêmes contrôles qu'un dépôt : licence, provenance, empreinte, dédup, journal. Preuve : une œuvre importée est lue par deux clients et n'est modifiable par aucun.
- **Point 5, licences en base.** Le contrôle de source s'applique aussi à `UPDATE` de `reference_provenance`, pas seulement à `INSERT`. Seule la plateforme peut créer ou promouvoir une source `prod_verified`. Tests SQL directs sous `antenly_tenant`.
- **Point 6, ISRC.** `metadata.identifiers.isrc` suit le même contrôle de format et doit être cohérent avec le champ `isrc`. L'unicité s'applique dans chaque périmètre : un client, ou le catalogue commun. L'ISRC privé d'un client ne bloque plus un autre client et aucun message ne révèle son existence.
- **Point 8, couverture.** La jointure se fait sur artiste et titre, avec une normalisation qui rapproche les variantes d'accents (« Dëkkoo » et « Dekkoo »). Titre sans artiste dans le corpus : compté couvert seulement s'il est sans ambiguïté dans le catalogue, sinon compté à part comme ambigu, jamais comme couvert. Le rapport publie ce nombre. Aucun rapprochement approximatif.
- **Point 9, fusion sans réviseur en base (ISC-7).** Sous `antenly_tenant`, un simple `UPDATE reference SET status = 'merged'` passe aujourd'hui. La base refuse tout passage à `merged`, tout changement de `merged_into` et tout retour arrière qui ne correspond pas, dans la même transaction, à une ligne `reference_merge` (ou à son annulation) liée à une proposition approuvée et à une entrée de `catalog_journal`. Même refus à l'`INSERT` d'une référence déjà `merged`, et pour `pending_merge` ou `rejected` rendus `active` sans décision journalisée. La base vérifie aussi que `approved_by` porte un compte `admin` ou `catalog_reviewer` du même client si `app_user` permet de l'établir ; sinon, écris clairement dans `task_done.md` ce que la base ne peut pas prouver. Le parcours normal (proposition, approbation, rejet, annulation) d'Anvil continue de passer. Tests SQL directs sous `antenly_tenant`, contournements compris.
- **Point 10, rôle `catalog_reviewer` trop large (ISC-7).** Il a reçu `WRITE_TENANT`, qui ouvre aussi `POST /api/references`, `POST /api/channels` et `PUT /api/channels/{channel_id}/cadence`. Retire-lui `WRITE_TENANT` et crée une permission dédiée à la revue, portée seulement par `admin` et `catalog_reviewer`, exigée par les routes d'approbation, de rejet, d'annulation de fusion et de correction de droits. Le rôle garde la lecture du catalogue, rien d'autre. Les droits des quatre autres rôles ne changent pas. Tests HTTP avec un vrai jeton `catalog_reviewer` : 403 sur le dépôt d'œuvre, la création de chaîne et le changement de cadence, sans aucune écriture ; succès sur l'approbation, le rejet, l'annulation et la correction de droits. Ajoute un test qui parcourt toutes les routes d'écriture et refuse ce rôle partout ailleurs que dans la revue. Rejoue la preuve d'ISC-7 après cette correction.

Si le temps ou le quota manque, committe ce qui est fini et liste précisément les points restants dans `task_done.md` : un point non fait se dit, il ne se coche pas. Avant de cocher ou recocher ISC-3, ISC-5, ISC-7, ISC-8, ISC-9, ISC-12 ou ISC-14, Forge vérifie que le point correspondant est corrigé ; sinon `untick` avec la raison. **Aucun verify, aucun max, aucun complete, aucun merge.**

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
`/tmp/task_done.md`, écrit une seule fois. Première ligne exactement `{"status":"pass"}` si ta part est faite, sinon `{"status":"fail"}`. Ensuite : SHA, état de chacun des cinq points et de chacun des dix défauts d'audit, tests passés, échoués et sautés, prouvé et non prouvé séparés, données externes manquantes.
