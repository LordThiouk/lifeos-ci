# fr-01, ingestion en direct : Max global, en lecture seule (étape 6)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25`, PR #104 (brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Tu es **Max global** : tu juges la cohérence d'ensemble avant la clôture. Ce n'est pas la clôture : ne change pas `phase:`. Papa valide lui-même `complete` et le merge ensuite.

## Interdits
Lecture seule : aucune modification du code, de l'ISA ou du carry, aucune case cochée, aucun commit, push ou merge, aucun workflow lancé, aucune machine distante contactée.
Journaux publics : aucun secret, IP, e-mail, nom de fichier audio, titre ni URL de flux réelle. N'ouvre pas `models.txt`, `tools/annotation-clips`, `tools/engine-bench`.

## Faits et limites, dits d'avance (ils ne valent pas ton verdict : vérifie-les)
- L'audit du 2026-12-25 (run 51706196576) avait trouvé que plusieurs classes n'étaient pas branchées au vrai worker. Un critère ne compte que si le comportement
  passe par `scripts/ingest/run_worker_v2.py`. Cherche en priorité ce qui serait resté débranché.
- **ISC-1, 2, 3 et 20** portent la signature HUMAIN de Papa. L'endurance de 24 h d'ISC-1, 2 et 3 a été mesurée sur une version antérieure du worker ; les données brutes sont sur une machine
  hors de portée ici. Pour ISC-20, l'ancienne mesure de coût utilisait un compteur corrigé depuis : une mesure réelle de 24 h avec le nouveau compteur reste à faire. Dis clairement si, selon toi,
  ces limites interdisent la clôture ; ne fais pas comme si la mesure existait.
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
- **Huitième passage (run 52002994927, HEAD `29a816fd`)** : 3 PASS sur 3, étape 5 signée. Preuves du lot refaites sur le code `2757bf68` (run 51992280765, heure 19:00 à 20:00 UTC complète). Remarque non bloquante de l'audit, non corrigée :
  si `fsync` échoue **après** une écriture complète dans un journal partagé (`costs.jsonl`), la même ligne de coût peut être écrite deux fois (`writers.py`, `flush_costs`). Remarque de la sécurité : conteneur en root et dépôt monté en écriture, configuration de développement documentée. Donne ton avis sur les deux.
- **Max par lot (run 52007553876, HEAD `b77ec40e`)** : PASS, 371 tests sur 371. Le Max global du même run s'est arrêté avant toi, sur trois références légitimes que l'outil refusait (corrigé dans lifeos-ci #138). Les contrôles mécaniques te signalent quatre scripts
  « hors dépôt » sous `/tmp/` : ce sont les scripts d'écoute temporaires des anciennes et nouvelles preuves d'ISC-13 et A3, jamais versionnés. À toi de dire si les résultats consignés suffisent. Autre limite connue : au-delà de 50 000 lignes d'état en attente (disque plein très longtemps), les plus anciennes sont perdues avec une alerte.
- Fusion dans `100b0c34` : `main` (`8d7c9cd6`, fr-14) fusionné dans la branche le 2026-12-26 avec l'accord de Papa, trois conflits réglés (`api/pyproject.toml`, `security/app.py`, `docs/isa-graph.md`) ; une seule exception `.gitleaksignore`, par empreinte, pour un jeton factice de test ; trois tests de séparation par client ajoutés. Le code venu de fr-14 a sa propre ISA : juge ici fr-01 et la fusion. Jamais `pkill` ni `killall`, et aucune attente muette de plus de 2 minutes (coupure à 6).
- **Convention de l'ISA** (« `offline` sur arrêt », documentée) : à l'arrêt voulu, la fenêtre en cours est `offline` même si un début de son a été capté ; le manifeste garde les segments. Ce n'est pas une contradiction.
- La cadence saisie par l'API est gardée en mémoire dans cette tranche ; le worker lit la sienne dans le CSV, avec la même règle de validation. Le stockage en base n'est pas dans fr-01.
- Le cas « la source s'arrête pendant que des erreurs de décodage continuent » laisse l'état `alive` : c'est la règle d'ISC-15 (un échec local n'accuse pas la source).
- La bascule par région et la file sont prouvées avec un vrai serveur NATS lancé en conteneur dans la CI, pas sur les machines de production. Aucun déploiement n'a eu lieu.
- Les fenêtres courtes (0,5 s) et l'horodatage ont été corrigés le 2026-12-25 : paquets de 20 ms avant le découpage, fin de fenêtre calée sur la durée du son.

## À faire, une fois
Une commande muette 360 s est coupée : lance les longues en arrière-plan vers un fichier et affiche une ligne par minute.
1. **Branchement** : pour ISC-13, 14, 15, 16, 17 et 23, donne le fichier et la ligne où le vrai worker appelle le comportement, et le test qui le prouve en lançant ce worker.
2. **Tests** : depuis `api/`, `uv run pytest tests/ingest -q -rs`. Les tests JetStream exigent Docker : un test sauté n'est pas une preuve.
3. **FFmpeg** : `Dockerfile.ingest-v2` compile une source épinglée sans GPL ni nonfree ; `scripts/ingest/check_ffmpeg_lgpl.sh` le contrôle.
4. **ISA** : but, critères, anti-critères A1 à A6, décisions et dernières preuves disent-ils la même chose ? Les anciennes preuves datées sont un historique : seule la dernière par critère compte.
5. **Carry** : étapes 1 à 5 signées ; l'étape 6 ne l'est pas encore, c'est normal.
6. **PR entière** (`git diff --stat origin/main...HEAD`) : fichier hors sujet, fichier de travail, secret, gros binaire, dépendance GPL ou AGPL ?
7. Un défaut réel interdit-il la clôture ?

Bloque seulement pour un défaut réel et démontré (fichier, ligne, preuve). Le reste va en « remarques ».

## Verdict
Écris `/tmp/task_done.md`. Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis : sorties finales des tests ; points bloquants ; remarques ; ce que Papa doit décider avant
`complete` ; **PROUVÉ par moi** séparé de **PAS VÉRIFIÉ par moi**. Puis arrête-toi.
