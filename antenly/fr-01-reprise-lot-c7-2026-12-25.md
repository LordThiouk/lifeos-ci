# fr-01, lot C7 : preuves fraîches sur le vrai worker (Forge)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Le code est fini. **Ne modifie aucun code ni test** : si quelque chose est rouge, n'interromps pas l'heure complète ni les autres contrôles : laisse le critère décoché, finis le reste et rends `fail` à la fin avec la sortie.

## Pourquoi ce lot
Le cinquième `verify` (run 51888756773) a rendu trois BLOCK : cinq défauts, corrigés dans `df54c99e`, puis deux de plus trouvés par une relecture à blanc (51896664361), corrigés dans `e9302fd8`. Puis `main` (`8d7c9cd6`, fr-14) a été fusionné dans la branche. Puis `verify` 51952897679 a rendu un BLOCK sur ISC-15 (disque plein pendant l'écriture du son), corrigé dans `3472e92a` puis `ac502029`, `d88144c0`, `8d4fa5cc` et `2757bf68` (relectures 51963544986, 51969796519, 51977450690 et 51980485564), le HEAD de code : toutes les preuves sont à refaire dessus, même celles déjà écrites pour `100b0c34`. Rappel de ce qui précède :
Le quatrième `verify` (run 51861503233) a rendu PASS pour l'audit et BLOCK pour la sécurité : une playlist HLS pouvait contourner la garde réseau par `httpproxy://`. Une relecture à blanc (51868557507) a trouvé la même faille par une playlist variante. Les deux sont corrigées. Toutes les preuves sont à refaire sur le HEAD actuel.
Une preuve ne compte que si elle nomme un test qui lance le vrai worker, là où le tableau l'exige.

## 0. Avant tout : ne te fais pas couper, et reprends ce qui existe
Le lot précédent (51911411428) a échoué parce qu'un `sleep 450` a dépassé les 360 s de silence : le pipeline a coupé l'agent et arrêté le worker de l'heure. Donc :
- **aucun `sleep` de plus de 120 s, aucune commande au premier plan de plus de 3 minutes** ; une ligne affichée à chaque étape ; réfléchis court.
- Jamais `pkill`, `killall` ni motif de nom : arrête seulement le PID exact que tu as lancé.
- Si tu reprends après un autre modèle : lis `git log -8` et les preuves déjà commitées sur le HEAD de code `2757bf68`, ne les refais pas. Regarde `/tmp/lotc7_hour` : si le worker de l'heure n'a pas tourné sans interruption de 19:00 à 20:00, laisse ISC-13 non prouvée, finis tout le reste et dis-le.

## 1. Tout de suite, dans la première minute : l'heure complète (ISC-13)
Le script est prêt et testé : recopie-le **tel quel** dans `/tmp/lotc7_hour/heure.py`, puis lance-le en arrière-plan depuis `api/` :
`mkdir -p /tmp/lotc7_hour && nohup uv run python /tmp/lotc7_hour/heure.py "$(cd .. && pwd)" /tmp/lotc7_hour 19:30:00 20:00:45 > /tmp/lotc7_hour/script.log 2>&1 &`
Il lance le vrai worker (fenêtres et segments de 10 s) sur deux flux locaux jusqu'à **20:00:45 UTC**, coupe le second flux à 19:30 (`timeout` puis `unavailable` attendus) et écrit un point toutes les 2 minutes dans `/tmp/lotc7_hour/progress.log`. Il faut l'heure UTC 19:00 à 20:00 en entier.
**Le pipeline mesure ton silence à toi, pas celui du script** : tant que l'écoute tourne, affiche ce point toi-même toutes les 2 à 3 minutes, entre deux tests ou en attendant : `sleep 110; tail -1 /tmp/lotc7_hour/progress.log`.

```python
"""Heure d'écoute ISC-13 : vrai worker, deux flux locaux, un point toutes les 2 min."""
import datetime as dt, json, os, subprocess, sys, time
from pathlib import Path
ROOT, OUT, CUT, END = Path(sys.argv[1]).resolve(), Path(sys.argv[2]), sys.argv[3], sys.argv[4]
STEP = float(os.environ.get("POINT_S", "120"))
sys.path.insert(0, str(ROOT / "api/tests/ingest"))
from worker_v2_helpers import start_realtime_stream

def at(hms):
    h, m, s = map(int, hms.split(":"))
    return dt.datetime.now(dt.UTC).replace(hour=h, minute=m, second=s, microsecond=0).timestamp()

cut, end = at(CUT), at(END)
data = OUT / "data"
data.mkdir(parents=True)
a, stop_a, _ = start_realtime_stream(hold_s=5400)
b, stop_b, _ = start_realtime_stream(hold_s=5400)
(OUT / "channels.csv").write_text(f"channel_id,source,url\nch-hour-a,http,{a}\nch-hour-b,http,{b}\n")
worker = subprocess.Popen(
    [sys.executable, str(ROOT / "scripts/ingest/run_worker_v2.py"), "--channels", str(OUT / "channels.csv"),
     "--data-dir", str(data), "--duration", str(int(end - time.time())), "--segment-s", "10", "--state-window-s", "10"],
    env={**os.environ, "ANTENLY_INGEST_ALLOW_PRIVATE_NETWORK": "1"},
    stdout=(OUT / "worker.log").open("w"), stderr=subprocess.STDOUT)

def point(note=""):
    seen = {}
    path = data / "states.jsonl"
    for line in path.read_text().splitlines() if path.exists() else []:
        row = json.loads(line)
        c = seen.setdefault(row["channel_id"][-1], {})
        c[row["state"]] = c.get(row["state"], 0) + 1
    text = f"{dt.datetime.now(dt.UTC):%H:%M:%S} worker={'en marche' if worker.poll() is None else worker.returncode} {seen} {note}"
    with (OUT / "progress.log").open("a") as log:
        log.write(text + "\n")
    print(text, flush=True)

(OUT / "pids").write_text(f"script={os.getpid()} worker={worker.pid}\n")
next_point, done = 0.0, False
while worker.poll() is None:
    if not done and time.time() >= cut:
        stop_b(); done = True; point("second flux coupe")
    if time.time() >= next_point:
        point(); next_point = time.time() + STEP
    time.sleep(1)
stop_a()
point("FINI")
```

Quand `progress.log` dit `FINI` (vers 20:01), **sans filtrer ni retoucher le journal** : lance le ClickHouse de `docker-compose.yml` (image et port du dépôt), applique `migrations/clickhouse/003_ingestion.sql` puis `005_coverage_sampled.sql`, et depuis `api/` :
`uv run python -m antenly_api.eval.coverage --window=10s --hourly --load /tmp/lotc7_hour/data/states.jsonl`, puis la commande exacte de l'ISA `uv run python -m antenly_api.eval.coverage --window=10s --hourly`.
Attendu : l'heure 19:00 publiée pour les deux chaînes (360 fenêtres, 0 trou), les heures entamées annoncées `PARTIELLE`, 0 fenêtre ajoutée si on rejoue. Vérifie `coverage_hour` par une requête. Arrête le conteneur ensuite. Si tu démarres après 19:00 UTC ou si l'heure est incomplète, laisse ISC-13 décochée et dis-le.

## 2. Pendant ce temps : image et tests
Aucune commande au premier plan de plus de 3 minutes ; les longues vont en arrière-plan vers un fichier, une ligne d'avancement par minute.
- `docker build -f Dockerfile.ingest-v2` réel, puis **dans l'image** : `check_ffmpeg_lgpl.sh`, `ffmpeg -hide_banner -buildconf`, `ffmpeg -hide_banner -protocols` (https présent), et une capture HTTP et une HLS locales
  avec `-af aresample=8000,asetnsamples=n=160:p=0 -ac 1 -ar 8000 -c:a pcm_s16le -f segment`. Colle ces sorties dans ton rapport.
  Toujours dans l'image, vérifie que `httpproxy` est présent et qu'une lecture **HTTPS** passe par le relais : petit serveur HTTPS local à certificat de test, `netguard.GuardProxy(is_public=lambda _ip: True)` et `http_proxy` dans l'environnement
  de ffmpeg ; puis le même essai avec `GuardProxy()` normal, qui doit refuser.
  Dans l'image aussi, **sans Landlock** (ffmpeg lancé directement, `http_proxy` posé vers `GuardProxy(is_public=lambda ip: str(ip) == "127.0.0.1")`, écouteur piège sur 127.0.0.2), rejoue les 25 playlists de `_traps()` de `test_worker_v2_netguard.py` (segment, variante, `EXT-X-MEDIA`, clé, map)
  avec ffmpeg et ffprobe : 0 connexion à l'écouteur local, et un HLS normal passe. Lance aussi `check_ffmpeg_relay.sh` dans l'image.
- Dans `api/` : `uv run ruff check .`, `uv run pytest tests/security/test_hardening_tenant_transmission.py -q` (29 attendus), puis tout `tests/ingest` avec `-q -rs`, par groupes de fichiers. Les tests JetStream et ClickHouse doivent **passer**, pas être sautés (Docker est là).

## 3. Preuves, une par une, avec `ISATool.ts tick --isc … --evidence "…"`
Le texte dit la commande, le nom du test, le résultat réel et finit par `[@<sha court du HEAD de code>]`. N'écris jamais un chiffre que tu n'as pas vu.

| Critère | Preuve exigée |
|---|---|
| ISC-13 | l'heure complète du point 1 (vrai worker vers vrai ClickHouse), `test_worker_v2_netguard.py::test_redemarrage_tardif_dit_l_absence_du_worker`, `test_coverage_clickhouse.py` (0 sauté) et `test_ingest_coverage.py` |
| ISC-14 | `test_cadence_validation.py`, `test_worker_v2_cadence.py::test_worker_v2_100_fenetres_consecutives_500ms`, `::test_worker_v2_changement_cadence_sans_redemarrage`, `::test_worker_v2_cadence_invalide_refusee_garde_ancienne` |
| ISC-15, A4 | `test_worker_v2_disk_full.py` (31 attendus, 0 sauté ; lance simplement `uv run pytest`, le test monte lui-même son petit disque, ne tape aucun `sudo` ; run 51980485564 l'a déjà joué ici sans saut : vrai petit disque plein et processus tué, vrai worker), `test_worker_v2_states.py::test_disque_plein_au_demarrage_reel_l_etat_porte_la_cause`, `::test_journal_non_ecrit_ne_maquille_pas_l_etat`, `test_worker_v2_bad_url.py` (vrai worker), `test_worker_v2_local_failure.py` et `test_worker_v2_netguard.py::test_redemarrage_dans_la_meme_fenetre_une_seule_ligne` (vrai worker), `test_worker_v2_states.py::test_disque_plein_aucune_ligne_d_etat_perdue`, `test_local_failure_isolation.py` |
| ISC-16 | `test_worker_v2_media_type.py` (vrai worker), `test_media_type_detect.py` |
| ISC-17 | `test_worker_v2_hls_switch.py` (vrai worker, bascule chronométrée : note les secondes affichées avec `-s`), `test_worker_v2_manifest.py`, `test_manifest_resolution.py` |
| ISC-23 | `test_worker_v2_jetstream.py::test_secours_demarre_apres_la_mort_du_primaire_dit_l_absence` et `::test_bascule_region_reelle_secours_puis_retour_sans_double_capture` (vrais workers, vrai NATS), `test_region_failover.py` |
| ISC-4, 7, 9, 10, 11, 12, 18, 19, 21, 22, A1, A2, A3, A5, A6 | la commande de la Test Strategy de l'ISA ou le test déjà cité par la preuve précédente, rejoués maintenant ; pour ISC-12, ajoute `test_worker_v2_long_outage.py` (vrai worker, 2 attendus, 0 sauté) ; pour A3, montre aussi qu'aucun WAV ne reste après un vrai worker |

Pour les critères déjà cochés, écris quand même la nouvelle preuve. ISC-1, 2, 3 et 20 portent la signature de Papa : n'y touche pas. ISC-5, 6 et 8 restent ouvertes.
Ajoute dans `Decisions` une ligne datée : verify 51888756773 : trois BLOCK ; corrigé : absences publiées dans la file avec leur propre clé, échec disque au démarrage porté par l'état, URL inutilisable écartée et jamais journalisée, chaîne sans URL suivie `offline`, test HLS indépendant de l'heure de départ ; convention gardée : la fenêtre en cours à l'arrêt voulu est `offline`. Relecture à blanc 51896664361 : un journal non écrit garde l'état observé, une ligne sans URL est suivie `offline`. N'ajoute pas cette ligne si elle y est déjà. Ajoute une ligne datée : 2026-12-26, accord de Papa : `main` (`8d7c9cd6`) fusionné dans la branche, trois conflits réglés ; une seule exception `.gitleaksignore` pour un jeton factice de test ; séparation par client des fonctions de couverture prouvée par trois tests. Et : verify 51952897679, une panne de notre machine (disque, mémoire, ffmpeg, processus de chaîne) n'accuse plus la source, l'écoute reprend seule.
Commite les preuves au fur et à mesure (l'ISA seule). Garde ISC-13 pour la fin.

## 4. Fin
`ISATool.ts verify` et un arbre propre. Le workflow signe le build si tout est à jour.

## Règles
- **Journaux publics** : aucun secret, jeton, IP, e-mail, nom de fichier audio ni URL de flux réelle. Chiffres agrégés. Sorties bavardes dans `/tmp/*.log`.
- `ISA.md` uniquement par `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts`. Ne reformule aucun critère. Ne touche jamais `fullrun-carry.json`, `.fullrun`,
  `models.txt`, `tools/annotation-clips`, `tools/engine-bench`, la segmentation (PR #100), le catalogue (PR #103), les directs sociaux (PR #105).
- Aucun fichier de travail (prompt, plan, journal, capture audio, binaire) dans le dépôt. `phase:` reste `verify`.
- Petits commits, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Jamais `reset` vers un ancien commit, `--amend`, `rebase`, `stash` : une sauvegarde automatique committe
  pendant ton travail. Pas de push (le harnais pousse), pas de merge, aucun workflow lancé, aucune machine distante contactée.
- Licences permissives seulement (MIT, Apache-2.0, BSD, ISC), FFmpeg LGPL ; 0 GPL/AGPL ; clean-room. Aucune liste de chaînes en dur.
- Une commande muette 360 s te fait couper : lance les longues vers un fichier, une ligne d'avancement par minute. Garde 10 min pour conclure.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` si ta part est finie et verte, sinon `{"status":"fail"}`. Puis : SHA, ce qui est branché (fichier et ligne),
tests passés, échoués, sautés avec raison, PROUVÉ séparé de PAS VÉRIFIÉ.
