# Build fr-01 F6 — correctifs avant soak v2 (sonde GET, URL de secours, limites compose)

Contexte : avant de relancer le soak v2 de 24 h, trois correctifs sont nécessaires sur la feature F6. Ne touche à rien d'autre.

## 1. source_probe : passer de HEAD à GET
- Faire une requête GET en mode stream : lire quelques Ko, puis fermer la connexion.
- Garder le même timeout et le même format de sortie daté (inchangé).
- Tests :
  - un serveur qui répond 400 au HEAD et 200 au GET doit être compté comme joignable ;
  - un 404 au GET reste un échec ;
  - la limite de lecture est respectée (on ne télécharge pas le flux entier).

## 2. channels-10.csv : URL de secours
- afia-fm-93-0-dakar : ajouter l'URL de secours https://stream.zeno.fm/uy7j1gnua4gtv
- africa7-fm-90-7 : prendre une deuxième URL dans data/inventory, différente de https://stream.d24tv.com/radio/a7radio.mp3. S'il n'en existe aucune, le dire clairement dans le rapport et ne faire échouer que ce point.
- Respecter le format multi-URL déjà lu par le worker (ne pas inventer un nouveau format).
- Test : une chaîne avec 2 URL les charge dans l'ordre (principale puis secours).

## 3. docker-compose.ingest-v2.yml : limites réelles et service de sonde
- worker :
  - cpus 1.5, memory 2g, sous une forme qui fonctionne avec docker compose sans swarm ;
  - restart "no" ;
  - garder --mem-mb 512 si le worker l'utilise.
- nouveau service probe :
  - lance la sonde toutes les 60 s ;
  - 0.25 vCPU, 256 Mo, restart "no" ;
  - écrit dans le dossier des rapports du soak.
- Test YAML qui vérifie ces valeurs.

## Règles
- Rejouer pytest dans ce job et joindre la sortie brute des tests.
- Cocher les ISC de F6 uniquement avec ISATool tick --evidence, et seulement si les tests sont verts.
- Ne jamais éditer le fichier ISA à la main.
- Ne pas toucher au seuil de 300 s, à la fenêtre de 24 h, ni aux ISC hors F6.
- Aucun secret, jeton ni adresse IP dans le code, les logs ou le rapport.
