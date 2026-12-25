# fr-01, lot A : états réels, silence, type de média, sous-flux (Engineer)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Lis d'abord, dans l'ISA, « Plan de correction (Serena, 2026-12-25) » et les constats du 2026-12-25. Règle du lot : **un comportement ne compte que s'il
passe par le vrai worker** (`python3 scripts/ingest/run_worker_v2.py` lancé en processus, sur un serveur de flux local). Une classe testée seule ne prouve rien :
c'est le défaut trouvé par l'audit. Tests d'abord, sans toucher aux seuils de l'ISA, sans affaiblir ni sauter un test existant.

## À faire
1. **États (ISC-13, ISC-15, A4)**. Une ligne par fenêtre de 10 s et par chaîne, dans un journal `states.jsonl` lisible tel quel par
   `python -m antenly_api.eval.coverage --window=10s --hourly --input` : fenêtres alignées sur l'horloge UTC, sans trou ni chevauchement, coupures comprises.
   Passe par `LocalFailureIsolator` : arrêt réel = `timeout` puis `unavailable` en 60 s au plus ; échec local (décodage, disque, mémoire, tampon) =
   reste `alive`, compteur, cause et lieu publiés. `offline` : arrêt voulu ou chaîne sans source. L'état survit à une relance du processus de la chaîne :
   une chaîne qui boucle en relance finit bien `unavailable`, et ce sont le superviseur et la chaîne ensemble qui ne publient qu'une ligne.
2. **Vrai silence**. `silent` vient du niveau sonore mesuré sur les échantillons de la fenêtre (RMS en dBFS, seuil configurable, défaut documenté), pas d'un
   écart d'horloge. L'écart d'horloge devient un champ à part et ne change plus l'état. Un son faible mais présent reste `alive` : teste les deux côtés du seuil.
   Vérifie l'effet sur `audit_gaps.py`, `soak_report.py`, `uptime.py`, `check_stall.py` et adapte ce qui lisait l'ancien sens.
3. **Type de média (ISC-16)**. À la première capture réussie, le worker sonde le contenu, appelle `record_first_capture`, persiste type et date, publie l'écart avec
   le type déclaré (colonne optionnelle du CSV des chaînes), et le manifeste porte le type détecté, plus jamais `audio` par défaut. Une sonde en échec ne coupe pas la capture
   et n'invente pas de type ; elle est retentée.
4. **Sous-flux HLS (ISC-17)**. Le worker passe `resolve_manifest` au pool, y compris quand la chaîne n'a qu'une URL. Lecture du manifeste bornée en temps et en taille,
   schémas http(s) seulement, pas d'accès aux adresses privées sauf option de test explicite. Bascule sur le second sous-flux en 10 s au plus. La rotation du superviseur
   doit reconnaître un sous-flux comme appartenant à son URL déclarée.
5. Tests d'intégration dans `api/tests/ingest/test_worker_v2_states.py`, `test_worker_v2_media_type.py`, `test_worker_v2_manifest.py` (vrai processus, flux local :
   son, silence numérique, coupure, vidéo, master à deux variantes dont la première meurt). Puis `ruff check` et tout `tests/ingest` depuis `api/` :
   `PYTHONPATH=src:../tools/inventory uv run python -m pytest tests/ingest -q -rs`. Deux tests `uptime` échouent déjà (dates figées) : laisse-les au lot C.

Ne coche rien : le lot C le fera sur preuve fraîche.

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
