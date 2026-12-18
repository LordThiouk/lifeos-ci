# Build fr-01 — correctifs après le soak v2 24 h (coûts, durée, reprise worker, HLS/Icecast)

Contexte : le soak v2 de 24 h sur Hermes (commit 75d23149, 2026-12-17T19:27:04Z → 2026-12-18T19:27:08Z) a laissé 4 points bloquants pour ISC-1, ISC-2, ISC-3 et ISC-20. Corrige les 4 points ci-dessous sur la branche de la PR #53. Ne touche à rien d'autre.

Faits relevés dans les journaux du soak v2 :
- audit_gaps --source=http : « VIOLATION: fenetre observee 86391s < 86400s demandee » et « VIOLATION: africa7-fm-90-7: trou worker 306s > 300s de 2026-12-18T00:21:51Z a 2026-12-18T00:26:57Z ».
- Chronologie africa7-fm-90-7 : dernier segment alive finit à 00:21:51 ; sonde 404 à 00:22:25 ; sonde de nouveau 200 à 00:23:32 ; le superviseur n'écrit « restart:stall:attempt=1 » qu'à 00:26:51, soit 300 s après le dernier segment (= stall_timeout_s par défaut, max(30×segment_s, 300)) ; reprise alive à 00:26:57. Le worker est donc resté bloqué ~3 min 25 s après le retour de la source, jusqu'au délai du watchdog de stall.
- audit_gaps --source=hls et --source=icecast : rc=2 « aucun segment pour la source ». Le manifeste ne contient que source=http (86 296 lignes). data/ingest/channels-10.csv n'a que des lignes source=http.
- cost_report : le worker écrit plusieurs lignes par chaîne, heure et cadence (6 238 lignes pour 500 clés chaîne/heure/cadence, jusqu'à 13 lignes par clé), car channel_loop.flush_costs écrit le seau courant toutes les cost_flush_s (300 s) puis le vide. cost_report.py (_collect) refuse deux lignes de même clé avec des octets différents : « mesuree deux fois avec des octets differents ».

## 1. ISC-20 — costs.jsonl / cost_report.py
- Faire en sorte que cost_report.py obtienne une seule mesure par (channel_id, hour_utc, cadence_s) à partir des lignes partielles écrites par le worker : additionner les octets des lignes partielles d'une même clé (ce sont des morceaux successifs d'une même heure, pas des doublons). Garder le refus des données illisibles et l'interdiction d'extrapoler.
- Alternative acceptable : faire écrire au worker une seule ligne canonique par clé. Dans ce cas, cost_report.py doit quand même lire correctement les costs.jsonl déjà produits par le soak v2.
- Ne pas changer la sémantique de --window-start / --window-hours.
- Tests : un costs.jsonl avec plusieurs lignes partielles par clé et par cadence donne un rapport OK ; une cadence absente reste une VIOLATION ; la fenêtre --window-start + --window-hours=24 fonctionne.

## 2. ISC-1 — marge de durée
- Le soak a été lancé avec --duration 86400 (worker) et --duration-s 86400 (sonde) ; la fenêtre observée fait 86 391 s, il manque 9 s (démarrage, arrêt à la borne de segment).
- Ajouter dans le dépôt un script de lancement/fin du soak réutilisable (par exemple scripts/ingest/soak_run.sh, ou un réglage équivalent) qui lance worker et sonde avec une durée d'au moins 86 700 s (24 h 05), pour que la fenêtre observée soit toujours ≥ 86 400 s. Le script de fin doit appeler cost_report avec --window-start=<début du soak> --window-hours=24 (et non --day=D-1), et audit_gaps pour http, hls et icecast avec --probes.
- Ne pas modifier le seuil de 86 400 s ni la logique d'audit_gaps sur la fenêtre.
- Test : le script utilise une durée ≥ 86 700 s et la fenêtre glissante pour cost_report.

## 3. ISC-1 — reprise africa7-fm-90-7 (306 s)
- Diagnostiquer dans scripts/ingest/worker_v2 (ffmpeg_tap.py, channel_loop.py, runtime.py) pourquoi, quand la source HTTP répond 404 puis revient, ffmpeg/la boucle ne se reconnecte pas vite : ffmpeg bloqué sur une connexion morte, pas de délai de lecture (rw_timeout), fin de session non détectée, attente du watchdog de stall à 300 s, rotation d'URL.
- Corriger pour que la capture reprenne nettement avant 300 s après le retour de la source (objectif : moins de 60 s), par exemple en détectant l'absence de données plus tôt et en reconnectant, sans dépendre du watchdog de stall à 300 s.
- Ne pas changer le seuil de 300 s des critères, ni audit_gaps.
- Test unitaire/intégration : une source qui coupe (404 ou connexion muette) puis revient ; prouver que la reprise arrive bien en dessous de 300 s (idéalement < 60 s).

## 4. ISC-2 (HLS) et ISC-3 (Icecast) — chaînes dans la liste du soak
- Ajouter au moins une chaîne HLS et une chaîne Icecast, vérifiées joignables et décodables, dans la liste de chaînes du soak, pour que le manifeste contienne des segments source=hls et source=icecast.
- Sources candidates déjà dans le dépôt : data/inventory/channels.csv (TV avec URL .m3u8, par ex. a2i-tv-1080p, louga-tv-480p, gms-tv-1080p ; éviter celles marquées not-24-7 ou geo-blocked) et data/inventory/probes/2026-12-14T021147Z-pass1.jsonl (serveurs Icecast joignables, champ http_server « Icecast », par ex. africa-no-1, radio-sunuker, rts-chaine-nationale-rsi-92-5). Vérifier qu'elles répondent encore.
- Respecter le format channel_id,source,url lu par worker_v2/channels.py (colonne source = http | hls | icecast).
- Attention : le soak a été lancé avec --limit 10, et load_channels_csv s'arrête à 10 chaînes. Soit mettre les nouvelles chaînes de façon qu'elles soient prises, soit créer un CSV de soak mixte et indiquer dans le rapport la valeur de --limit à utiliser. Garder les 10 chaînes HTTP actuelles.
- La sonde doit aussi sonder ces chaînes.
- Test : le CSV du soak contient au moins une ligne hls et une ligne icecast, chargées par load_channels_csv avec la limite prévue.

## Règles
- Rejouer pytest (api/tests/ingest) dans ce job et joindre la sortie brute des tests.
- Ne cocher, ne décocher et ne supprimer aucune ISC. Ne jamais éditer le fichier ISA à la main.
- Ne pas affaiblir buildGuard ni verify-mech-checks. Ne pas toucher aux seuils 300 s et 24 h.
- Aucun secret, jeton ni adresse IP dans le code, les logs ou le rapport.
- Dans le rapport, lister ce qui devra être mis à jour sur Hermes au redéploiement du soak (durée, --limit, CSV, script de fin).
