# fr-01, lot C4 : preuves fraîches sur le vrai worker (Forge)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Le code est fini. **Ne modifie aucun code ni test** : si quelque chose est rouge, arrête-toi, laisse décoché et rends `fail` avec la sortie.

## Pourquoi ce lot
`verify` (run 51798530250) a trouvé quatre défauts réels, corrigés depuis dans le code. Toutes les preuves sont donc à refaire sur le HEAD actuel.
Une preuve ne compte que si elle nomme un test qui lance le vrai worker, là où le tableau l'exige.

## 1. Tout de suite, dans la première minute : l'heure complète (ISC-13)
Lance en arrière-plan, sortie dans `/tmp`, le vrai worker sur deux flux locaux en temps réel (réutilise `start_realtime_stream` de `api/tests/ingest/worker_v2_helpers.py`, `hold_s` de 5400 s, un petit script dans `/tmp`) :
mets `ANTENLY_INGEST_ALLOW_PRIVATE_NETWORK=1` dans son environnement (le worker refuse la boucle locale par défaut) ; fenêtres d'état de 10 s, segments de 10 s, durée allant jusqu'à **17:01:00 UTC**. Il faut l'heure UTC 16:00 à 17:00 en entier. Coupe le second flux vers 16:30 pour voir `timeout` puis `unavailable`.
Vers 17:01, garde seulement les lignes de 16:00 à 17:00 et lance, dans `api/` : `uv run python -m antenly_api.eval.coverage --window=10s --hourly --input <fichier> --output <fichier>`. Attendu : 360 lignes par chaîne, 0 trou,
une couverture par chaîne. Si tu démarres après 16:00 UTC ou si l'heure est incomplète, laisse ISC-13 décochée et dis-le.

## 2. Pendant ce temps : image et tests
Aucune commande au premier plan de plus de 5 minutes ; les longues vont en arrière-plan vers un fichier, une ligne d'avancement par minute.
- `docker build -f Dockerfile.ingest-v2` réel, puis **dans l'image** : `check_ffmpeg_lgpl.sh`, `ffmpeg -hide_banner -buildconf`, `ffmpeg -hide_banner -protocols` (https présent), et une capture HTTP et une HLS locales
  avec `-af aresample=8000,asetnsamples=n=160:p=0 -ac 1 -ar 8000 -c:a pcm_s16le -f segment`. Colle ces sorties dans ton rapport.
  Toujours dans l'image, vérifie que `httpproxy` est présent et qu'une lecture **HTTPS** passe par le relais : petit serveur HTTPS local à certificat de test, `netguard.GuardProxy(is_public=lambda _ip: True)` et `http_proxy` dans l'environnement
  de ffmpeg ; puis le même essai avec `GuardProxy()` normal, qui doit refuser.
- Dans `api/` : `uv run ruff check .`, puis tout `tests/ingest` avec `-q -rs`, par groupes de fichiers. Les 4 tests JetStream doivent **passer**, pas être sautés (Docker est là).

## 3. Preuves, une par une, avec `ISATool.ts tick --isc … --evidence "…"`
Le texte dit la commande, le nom du test, le résultat réel et finit par `[@<sha court du HEAD de code>]`. N'écris jamais un chiffre que tu n'as pas vu.

| Critère | Preuve exigée |
|---|---|
| ISC-13 | l'heure complète du point 1 (vrai worker) et `test_ingest_coverage.py` |
| ISC-14 | `test_cadence_validation.py`, `test_worker_v2_cadence.py::test_worker_v2_100_fenetres_consecutives_500ms`, `::test_worker_v2_changement_cadence_sans_redemarrage`, `::test_worker_v2_cadence_invalide_refusee_garde_ancienne` |
| ISC-15, A4 | `test_worker_v2_local_failure.py` et `test_worker_v2_netguard.py::test_redemarrage_dans_la_meme_fenetre_une_seule_ligne` (vrai worker), `test_local_failure_isolation.py` |
| ISC-16 | `test_worker_v2_media_type.py` (vrai worker), `test_media_type_detect.py` |
| ISC-17 | `test_worker_v2_hls_switch.py` (vrai worker, bascule chronométrée : note les secondes affichées avec `-s`), `test_worker_v2_manifest.py`, `test_manifest_resolution.py` |
| ISC-23 | `test_worker_v2_jetstream.py::test_bascule_region_reelle_secours_puis_retour_sans_double_capture` (vrais workers, vrai NATS), `test_region_failover.py` |
| ISC-4, 7, 9, 10, 11, 12, 18, 19, 21, 22, A1, A2, A3, A5, A6 | la commande de la Test Strategy de l'ISA ou le test déjà cité par la preuve précédente, rejoués maintenant ; pour A3, montre aussi qu'aucun WAV ne reste après un vrai worker |

Pour les critères déjà cochés, écris quand même la nouvelle preuve. ISC-1, 2, 3 et 20 portent la signature de Papa : n'y touche pas. ISC-5, 6 et 8 restent ouvertes.
Ajoute dans `Decisions` une ligne datée : verify 51798530250 a rendu BLOCK pour quatre défauts (accès au réseau interne par DNS ou redirection, deux lignes d'état après un redémarrage rapide, coûts perdus à l'arrêt,
ffprobe orphelin), corrigés et testés sur le vrai worker (`test_worker_v2_netguard.py`).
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
