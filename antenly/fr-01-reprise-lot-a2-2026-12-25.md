# fr-01, lot A2 : finir et corriger le lot A (Engineer)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
**En cas d'écart entre ce prompt et le plan de Serena, ce prompt prime** (octets : un compteur par cadence, les deux mesurées le même jour ; messages : le PCM de la fenêtre est inclus). Le manifeste garde un champ `state` cohérent avec la ligne d'état, car les outils de mesure le lisent.
Lis d'abord, dans l'ISA, « Plan de correction (Serena, 2026-12-25) » et les constats du 2026-12-25. Règle du lot : **un comportement ne compte que s'il
passe par le vrai worker** (`python3 scripts/ingest/run_worker_v2.py` lancé en processus, sur un serveur de flux local). Une classe testée seule ne prouve rien :
c'est le défaut trouvé par l'audit. Tests d'abord, sans toucher aux seuils de l'ISA, sans affaiblir ni sauter un test existant.
Les lots précédents sont commités : lis `git log` et `git diff origin/main...HEAD`, continue sans le refaire. S'il est incomplet, finis-le d'abord.

## Reste du lot A
Le run précédent a atteint son plafond de temps. `test_worker_v2_manifest.py` a 2 tests en échec : `test_master_unique_resout_deux_sous_flux_bascule_second` et
`test_rotation_reconnait_sous_flux_comme_url_declaree`. Trouve la cause : corrige le worker s'il est fautif, le test seulement s'il est faux, sans changer le seuil de 10 s.

## Corriger le lot A (relecture du 2026-12-25)
a. `runtime.py`, `_emit_state_window` range un segment dans une fenêtre d'après l'instant de sa fermeture. Un segment de 10 s non aligné sur l'heure UTC, ou en retard de quelques dixièmes,
   laisse des fenêtres vides, donc de faux `timeout` sur un flux sain. Utilise l'intervalle réel du son (début, fin) et un court délai de grâce avant publication. Test : 5 min de flux continu
   décalé et irrégulier, 0 fenêtre `timeout`.
b. `channel_loop.py`, `connect` coupe la capture dès 10 s de silence. Une chaîne à une seule source perd alors du son à chaque silence. Essaie l'URL suivante seulement s'il y en a une, et ne crée
   aucun trou de plus de 300 s. Test avec une seule source : silence de 60 s puis son, aucune reconnexion.
c. La liste de télémétrie du superviseur (`_telemetry`) grandit sans fin sur une longue durée : borne-la ou vide-la après lecture, avec un test.
d. Le superviseur ne doit jamais télécharger un manifeste dans sa boucle de surveillance (`_owner_of`) : une source lente y bloquerait toutes les chaînes.


Pour finir : `ruff check .` dans `api/`, tout `tests/ingest` sans régression (les 2 tests `uptime` restent au lot C). Lance la suite complète une seule fois, à la fin : elle dure 4 min.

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
