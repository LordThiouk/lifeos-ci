# Antenly — script de mesure du P95 des requêtes (Papa, 2026-12-23)

Dépôt antenly, branche `tools/mesures-engine-p95` (créée depuis `e95d7c0`, les scripts de la mesure r5). Tâche courte : un script de mesure, rien d'autre.

## Interdits
- Ne modifie ni `engine/`, ni `api/`, ni `tools/mesures/bench.py`, ni `tools/mesures/bench.sh`, ni `ISA.md`. Aucun ISC coché. Pas de workflow ajouté ou lancé. Pas de merge, pas de push (le harnais pousse).
- Journal public : chiffres agrégés seulement, aucun nom de fichier audio, aucun secret.

## À livrer : `tools/mesures/p95.sh` et `tools/mesures/p95.py`
`bash tools/mesures/p95.sh <bras> <sha du moteur> landmark`, mêmes arguments, même préparation (`git checkout <sha> -- engine`, `uv sync`, `ANTENLY_CORPUS_AUDIO` depuis `CORPUS_DIR`) et même façon de construire catalogue et extraits que `bench.sh` et `bench.py` : `ensure_catalog`, `known_queries_dir`, `engine_binary` de `antenly_api.eval.fingerprint`. Les extraits doivent être exactement ceux de r5.

1. **Extraits réels.** Pour chacune des six conditions de `bench.py` (`clean`, `shift50`, `speed-1`, `speed+1`, `pitch-5`, `pitch+5`), les 10 000 extraits, un par un, sans parallélisme : un appel du binaire par requête, comme `engine/tests/test_index_perf.py` (`antenly <requête> <index>`). Une passe de chauffe de 50 requêtes, non comptée. Une requête refusée compte aussi dans le temps. Distingue une requête non identifiée d'une vraie erreur du binaire, qui doit arrêter la mesure.
2. **Son de synthèse.** Même protocole que `test_index_perf.py` : référence de 60 s, 200 requêtes, même graine. Réutilise ses fonctions (`engine/tests/conftest.py`) si elles s'importent proprement.
3. **Sortie** `RESULT_DIR/p95-<bras>.json`, nombres seulement : `coeurs`, `index_octets`, puis par condition et pour `synthese` : `n`, `mediane_ms`, `p95_ms`, `p99_ms`, `max_ms`, `erreurs`. Écris après chaque condition. P95 par rang, comme dans `test_index_perf.py`. Ajoute `"mesure": "processus complet, chargement de l'index compris"`.
4. `MESURE_LIMIT` limite le nombre d'extraits par condition, comme dans `bench.py`. Supprime les extraits d'une condition avant de passer à la suivante.

## Preuve
Sans corpus privé, lance le script sur `ef92f6de87de8cfde2cf607876e983e818adb36e` avec le catalogue synthétique et `MESURE_LIMIT=100` : code 0, JSON valide, six conditions plus `synthese`, 0 erreur. Remets ensuite `engine/` dans l'état de la branche. `git status --porcelain` propre, seuls les deux fichiers ajoutés.

Une commande muette 360 s te fait couper : calcul long en arrière-plan vers `/tmp/*.log`, avec progression. Un seul commit, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
Dernier acte : `/tmp/task_done.md`, première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis SHA et chiffres.
