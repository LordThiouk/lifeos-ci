# Build fr-01 — correctifs soak v3 : capture HLS (a2i-tv-1080p) et démarrage lent (allodakar-radio-tamtam)

Contexte : le smoke test de 15 min sur Hermes (commit 80deb9e4, 2026-12-18T21:53:19Z → 22:08:41Z, 12 chaînes) a donné 887 segments HTTP, 90 Icecast, 0 HLS. a2i-tv-1080p (hls) : 0 segment alive, seulement 2 lignes offline « restart:stall » (21:58:20 attempt=1, 22:03:21 attempt=2). allodakar-radio-tamtam (http) : premier segment alive seulement à 21:55:14 (+1 min 55 s). Le log worker contient 24 fois « session sans donnees depuis 30.1s (> 30.0s) : coupure et reconnexion » (message sans channel_id). Corrige les points ci-dessous sur la branche de la PR #53. Ne touche à rien d'autre.

## Causes vérifiées (tests ffmpeg réels dans l'image du worker, ffmpeg 5.1.9)

### A. HLS a2i-tv-1080p — le flux est bon, ce sont les options ffmpeg HLS qui bloquent
- URL : https://stream.sen-gt.com/A2itv/myStream/playlist.m3u8 → HTTP 200, WowzaStreamingEngine/4.8.5, master playlist avec une variante BANDWIDTH=4719100, CODECS="avc1.42c01f,mp4a.40.2". Sonde du smoke : 200 à chaque passage.
- tools/inventory/capture.py, input_args_for("hls") passe : -reconnect 1 -reconnect_streamed 1 -reconnect_at_eof 1 -reconnect_delay_max 30.
- Commande exacte du worker (avec -reconnect_at_eof 1), 60 s : uniquement « [https] Will reconnect at 138 in N second(s), error=End of file. » en boucle, puis tué : aucun segment écrit. Le flux HLS n'est pas cassé : -reconnect_at_eof fait reconnecter ffmpeg à chaque fin normale de playlist/segment.
- Même commande SANS -reconnect_at_eof (avec -re -reconnect 1 -reconnect_streamed 1 -reconnect_delay_max 30), sortie segment WAV 10 s : seg_000000 créé à 1 s (0 octet), complété à 11 s (160132 octets), puis un segment toutes les ~10 s jusqu'à 46 s. Sans aucune option reconnect, ni avec -re seul : audio AAC décodé en ~3 s.
- Conclusion : retirer -reconnect_at_eof des options de l'adaptateur HLS (garder les autres options utiles). Ne pas remplacer a2i-tv-1080p : la chaîne fonctionne.

### B. allodakar-radio-tamtam — connexions qui ne décodent rien, tuées à 30 s, puis backoff
- URL : https://playerservices.streamtheworld.com/api/livestream-redirect/SP_R3644495.aac?dist=onlineradiobox (302 → 200, audio/aacp).
- 6 essais avec la commande exacte du worker : 4 essais où seg_000000 reste à 0 octet jusqu'à ~11-12 s puis passe à 160170 octets (le muxer segment n'écrit qu'à la fermeture du segment de 10 s) ; 2 essais où ffmpeg ne produit RIEN pendant 45 s avec « Error while decoding stream #0:0: Invalid data found when processing input », « [aac] Number of bands (NN) exceeds limit (38). », « invalid band type ».
- Dans le smoke : « wav_duration_s: segment illisible /data/audio/allodakar-radio-tamtam/live-1797630803/seg_000000.wav (EOFError) » + « segment jeté (wav vide/tronqué) » à 21:53:59 et 21:54:34 : ce sont les sessions tuées à 30 s par enforce_data_timeout alors que seg_000000 était encore vide. Le démarrage normal (~12 s) tient sous 30 s ; ce sont les connexions qui tombent sur un flux non décodable qui dépassent 30 s.
- Ensuite le premier alive n'arrive qu'à +1 min 55 s : les reconnexions successives semblent espacées par le backoff. Vérifier dans ChannelWorker / PooledChannelWorker (tools/inventory/capture.py) comment le backoff grandit après un retour False de connect().

### C. Détection de données
- ffmpeg_tap._output_signature suit (nom, taille, mtime) des seg_*.wav. Comme le muxer segment laisse le segment courant à 0 octet jusqu'à sa fermeture (~10-12 s, parfois plus), la « donnée » n'est visible qu'à la fermeture d'un segment. Une session vivante qui progresse (stderr ffmpeg, temps de sortie) peut donc paraître inactive. Le message de coupure ne contient pas le channel_id, d'où l'impossibilité d'attribuer les 24 coupures.

## Correctifs demandés
1. HLS : dans input_args_for("hls"), supprimer -reconnect_at_eof 1 (ou le remplacer par une option qui ne reconnecte pas sur une fin normale de playlist). Vérifier que la reprise HLS après coupure reste rapide.
2. Démarrage / flux lent ou non décodable :
   - Ne pas tuer prématurément une session qui démarre : appliquer le délai de 30 s à une session déjà établie (au moins un segment complet produit), et laisser au démarrage une grâce plus longue mais bornée (par ex. jusqu'à ~60-90 s, strictement < 300 s), OU détecter l'activité réelle de ffmpeg (progression) plutôt que la seule taille des WAV.
   - Si ffmpeg signale des erreurs de décodage continues sans produire de segment, reconnecter sans attendre 300 s.
   - Limiter le backoff après une coupure « sans données » pour que la reprise reste bien en dessous de 300 s (objectif < 60 s), y compris quand plusieurs connexions de suite ne décodent rien.
   - Garder la reprise rapide (< 300 s, objectif < 60 s) quand un flux établi devient muet ou coupe : c'était le but du correctif africa7-fm-90-7 (trou 306 s au soak v2). Ne pas revenir au watchdog de stall à 300 s comme seul mécanisme.
3. Ajouter channel_id (et si utile l'adaptateur/source) dans le message « session sans donnees depuis ... » et dans les messages « segment jeté » / « wav_duration_s », pour pouvoir attribuer chaque coupure.
4. Tests dans api/tests/ingest/ :
   - input_args_for("hls") ne contient plus -reconnect_at_eof ; si possible un test avec un faux ffmpeg ou une vérification des arguments.
   - une session qui démarre lentement (premier segment après > 30 s mais dans la grâce) n'est pas coupée ;
   - un flux établi qui devient muet est coupé et reconnecté bien avant 300 s ;
   - le message de coupure contient le channel_id.
   - Rejouer pytest api/tests/ingest dans ce job et joindre la sortie brute.

## Règles
- Ne cocher, ne décocher et ne supprimer aucune ISC. Ne jamais éditer le fichier ISA à la main.
- Ne pas affaiblir buildGuard ni verify-mech-checks. Ne pas toucher aux seuils 300 s et 24 h, ni à audit_gaps.
- Correctif générique du worker, sans cas particulier codé en dur sur un channel_id.
- Aucun secret, jeton ni adresse IP dans le code, les logs ou le rapport.
- Dans le rapport, lister ce qui devra être redéployé sur Hermes avant le prochain smoke test de 15 min.
