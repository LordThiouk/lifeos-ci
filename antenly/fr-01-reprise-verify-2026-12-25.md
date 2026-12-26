# fr-01, ingestion en direct : vérification en lecture seule (étape 5)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25`, PR #104 (brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Tu tiens **un seul** des trois rôles (relecture de code, sécurité ou audit). Juge par toi-même.

verify-test-cmd: uv run --project api pytest api/tests/ingest -q

## Interdits
Lecture seule : aucune modification du code, de l'ISA ou du carry, aucune case cochée, aucun commit, push ou merge, aucun workflow lancé, aucune machine distante contactée.
Journaux publics : aucun secret, IP, e-mail, nom de fichier audio, titre ni URL de flux réelle. N'ouvre pas `models.txt`, `tools/annotation-clips`, `tools/engine-bench`.

## Faits et limites, dits d'avance (ils ne valent pas ton verdict : vérifie-les)
- L'audit du 2026-12-25 (run 51706196576) avait trouvé que plusieurs classes n'étaient pas branchées au vrai worker. Un critère ne compte que si le comportement
  passe par `scripts/ingest/run_worker_v2.py`. Cherche en priorité ce qui serait resté débranché.
- **ISC-1, 2, 3 et 20** portent la signature HUMAIN de Papa. L'endurance de 24 h d'ISC-1, 2 et 3 a été mesurée sur une version antérieure du worker ; les données brutes sont sur une machine
  hors de portée ici. Pour ISC-20, l'ancienne mesure de coût utilisait un compteur corrigé depuis : une mesure réelle de 24 h avec le nouveau compteur reste à faire. Ces limites sont déjà connues
  et remontées à Papa, qui tranche avant la clôture (`complete`). `verify` juge le code et les preuves automatiques : rappelle ces limites en tête des remarques, avec ton avis, mais ne rends pas `fail` pour elles seules.
  Ne fais jamais comme si la mesure existait.
- **ISC-5, 6 et 8** sont `[scope:phase-2]`, ouvertes par décision de Papa. ISC-6 et 8 sont reprises par `MEMORY/WORK/2026-12-25-fr-01-exploitation-pilote/ISA.md`. Leur absence n'est pas un blocage.
- **Premier passage de `verify` (run 51798530250) : BLOCK**, quatre défauts réels, corrigés dans `1441a89` : accès au réseau interne par un nom DNS ou une redirection (`tools/inventory/netguard.py`, relais local pour ffmpeg et ffprobe),
  deux lignes d'état après un redémarrage rapide, coûts perdus à l'arrêt, ffprobe orphelin. Tests : `test_worker_v2_netguard.py` et `test_worker_v2_hls_switch.py`. Contrôle que chaque correction tient, et cherche ce qu'elle aurait cassé.
  Les tests ouvrent la boucle locale par `ANTENLY_INGEST_ALLOW_PRIVATE_NETWORK=1` (posé dans `conftest.py`) ; le défaut du worker reste fermé.
- **Second passage (run 51819880348)** : audit PASS ; relecture BLOCK pour deux défauts, corrigés : couverture non alimentée par le worker (`coverage --load`, testé avec un vrai ClickHouse), ligne d'état perdue si le disque refuse (`_write_durable`).
  Silas n'a rendu aucun verdict (quotas). Deux relectures à blanc (runs 51826004884 et 51848105345) ont trouvé sept défauts de plus, corrigés : IPv6 interne ancien, arrêt pendant le démarrage, processus restants après `kill -9`, heure absente masquée, et trois cas limites de `worker_absent`.
- **Troisième passage (run 51840920626)** : relecture PASS, sécurité PASS (image construite, LGPL), audit BLOCK pour deux points. (1) Fenêtres sans état après un arrêt ou une bascule : corrigé, elles sont écrites `offline` / `worker_absent` et la
  couverture préfère la ligne d'un serveur qui a observé la fenêtre. (2) Double écoute si un seul serveur perd la file : choix assumé et documenté dans `docs/ingestion-v2.md` (s'arrêter risquerait de n'avoir aucune écoute) ; le doublon porte le même
  `message_id`, dédoublonné sur toute la rétention, et compte pour une seule fenêtre. ISC-23 demande la bascule en 60 s, pas l'exclusion mutuelle. Bloque si le doublon est compté deux fois.
- **Quatrième passage (run 51861503233)** : audit PASS, sécurité BLOCK : une playlist HLS contournait la garde par un segment `httpproxy://`. Corrigé : Landlock n'autorise à ffmpeg et ffprobe que le port du relais (`netguard.restrict_connect`), l'image contient un
  ffmpeg modifié qui refuse toute connexion TCP hors du relais (`scripts/ingest/ffmpeg-relay-only.patch`, contrôlé par `check_ffmpeg_relay.sh` ; une relecture à blanc, run 51868557507, avait trouvé la variante HLS), et le worker refuse de démarrer sans l'un des deux. Une liste blanche de protocoles ne convient pas : elle casse le HTTPS par relais. ffmpeg 7.1.1 exige aussi une extension connue : piège à tester avec `httpproxy://…/x.ts`.
- **Cinquième passage (run 51888756773)** : trois BLOCK. Corrigé dans `df54c99e` : absences publiées dans JetStream avec leur propre clé (elles n'écartent jamais une vraie écoute ; seules celles plus récentes que la rétention y vont, les autres restent dans `states.jsonl`), échec disque au démarrage porté par la ligne d'état suivante, URL inutilisable écartée au chargement et jamais journalisée, chaîne sans URL utilisable suivie `offline`. Puis dans `e9302fd8` (relecture à blanc 51896664361) : un journal non écrit garde l'état réellement observé et en porte la cause (`heard=True`) : une source morte reste `timeout` puis `unavailable`, un arrêt voulu reste `offline`.
- **Septième passage (run 51952897679)** : sécurité PASS, relecture BLOCK (ISC-15, disque plein pendant l'écriture du son), audit sans rapport (temps dépassé). Corrigé dans `3472e92a` puis `ac502029`, `d88144c0`, `8d4fa5cc` et `2757bf68` (relectures 51963544986, 51969796519, 51977450690 et 51980485564 : dossier de données plein sans arrêt du worker, chaîne jamais abandonnée après une longue panne, reprise bornée à 60 s, source morte pendant la reprise dite en 60 s, `--limit` par chaîne), HEAD de code : panne locale reconnue et attendue sans accuser la source (règle ISC-15 : `alive` avec `cause` et `local_failures`), chien de garde suspendu pendant l'attente, `test_worker_v2_disk_full.py` avec un vrai petit disque. La suite `tests/ingest` dure environ 20 minutes : lance-la une seule fois, en arrière-plan, et rends ton rapport avant 75 minutes.
- Fusion dans `100b0c34` : `main` (`8d7c9cd6`, fr-14) fusionné dans la branche le 2026-12-26 avec l'accord de Papa, trois conflits réglés (`api/pyproject.toml`, `security/app.py`, `docs/isa-graph.md`) ; une seule exception `.gitleaksignore`, par empreinte, pour un jeton factice de test ; trois tests de séparation par client ajoutés. Le code venu de fr-14 a sa propre ISA : juge ici fr-01 et la fusion. Jamais `pkill` ni `killall`, et aucune attente muette de plus de 2 minutes (coupure à 6).
- **Convention de l'ISA** (« `offline` sur arrêt », documentée) : à l'arrêt voulu, la fenêtre en cours est `offline` même si un début de son a été capté ; le manifeste garde les segments. Ce n'est pas une contradiction.
- La cadence saisie par l'API est gardée en mémoire dans cette tranche ; le worker lit la sienne dans le CSV, avec la même règle de validation. Le stockage en base n'est pas dans fr-01.
- Le cas « la source s'arrête pendant que des erreurs de décodage continuent » laisse l'état `alive` : c'est la règle d'ISC-15 (un échec local n'accuse pas la source).
- La bascule par région et la file sont prouvées avec un vrai serveur NATS lancé en conteneur dans la CI, pas sur les machines de production. Aucun déploiement n'a eu lieu.
- Les fenêtres courtes (0,5 s) et l'horodatage ont été corrigés le 2026-12-25 : paquets de 20 ms avant le découpage, fin de fenêtre calée sur la durée du son.

## À rejouer
Une commande muette 360 s est coupée : lance les longues en arrière-plan vers un fichier et affiche une ligne par minute.
- Depuis `api/` : `uv run ruff check .`, puis `uv run pytest tests/ingest -q -rs` (environ 17 min, lance-le dès le début en arrière-plan). Les tests JetStream et ClickHouse exigent Docker : s'ils sont **sautés**, dis-le et ne les compte pas comme prouvés.
- Depuis la racine : `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts verify` sur l'ISA, et `git diff --stat origin/main...HEAD`.

## Ce que chaque rôle regarde
- **Relecture de code** : branchement réel d'ISC-13, 14, 15, 16, 17 et 23, une seule ligne d'état par fenêtre de 10 s, cinq états, processus orphelins, erreurs avalées, tests qui ne prouvent rien.
- **Sécurité (Silas)** : accès au réseau interne par une URL ou un manifeste, identifiants NATS, URL ou secret dans un message ou un journal, entrées non bornées, image Docker, licences (FFmpeg LGPL :
  aucun `--enable-gpl` ni `--enable-nonfree` ; construis l'image et lance `scripts/ingest/check_ffmpeg_lgpl.sh` dedans si Docker est disponible).
- **Audit (Forge)** : chaque preuve cochée correspond-elle à son critère et à son seuil ? 0 perte et 0 doublon dans la file, bascule en 60 s au plus sans double capture, octets comptés par cadence.

Bloque seulement pour un défaut réel de ce périmètre, avec fichier, ligne et preuve. Le reste va en « remarques ».

## Verdict
Écris `/tmp/task_done.md`. Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis la ligne `verify-test-cmd: uv run --project api pytest api/tests/ingest -q`, les sorties finales des
tests (passés, échoués, sautés avec raison), points bloquants, remarques, **PROUVÉ par moi** séparé de **PAS VÉRIFIÉ par moi**. Puis arrête-toi.
