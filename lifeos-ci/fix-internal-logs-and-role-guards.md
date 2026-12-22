# Correctif générique lifeos-ci : logs internes opencode pour tous les agents + garde-fous de rôle par étape

## Contexte (règle Papa 2026-12-22)
1. **Logs internes opencode invisibles** : lors des `Silence 360s`, `UnknownError` et `rc=1` (ex. `seaglass-alpha-free`), les logs internes d'`opencode` (`~/.local/share/opencode/log/*` ou `--print-logs`) restent sur le runner éphémère et disparaissent. Il faut les capturer et les rendre visibles pour **tous** les agents et toutes les étapes qui passent par `_agent-run.yml`.
2. **Périmètre strict des sous-agents par étape** : chaque étape d'`isa-pipeline` doit être menée uniquement par les sous-agents concernés, sans débordement de rôle — en particulier **Serena** (et Vera / les rôles lecture seule) ne doivent pas modifier le code produit (Serena met à jour le plan / `ISA.md` uniquement ; le code revient à l'étape `build`).

## Règles strictes
- Correctif 100 % générique (aucun nom de produit, de dépôt métier ou d'ISC).
- Ne PAS changer l'ordre des modèles dans `models.txt`.
- Ne jamais exposer de secret, token, clé, IP ou e-mail dans les logs sauvegardés ou affichés (passer par le nettoyage/masquage existant ou un filtre dédié avant affichage et avant push sur `fullrun-logs/*`).
- Travaille uniquement sur la branche `fix/internal-logs-and-role-guards`. Ne touche jamais `main`, ne merge jamais la PR.

## Travail demandé
1. **Inspection** : lis `.github/workflows/_agent-run.yml`, `.github/workflows/isa-pipeline.yml`, `opencode/config/opencode.json`, les scripts de sauvegarde de logs (`fullrun-logs/*`), et les garde-fous existants par agent (`vera`, `serena`, `build`, `verify`, `max`, `task`).
2. **Capture et visibilité des logs internes d'`opencode` pour TOUS les agents** :
   - Active la journalisation interne d'`opencode` (vérifie les flags supportés par la version installée d'`opencode`, ex. `--log-level DEBUG` / répertoire `~/.local/share/opencode/log/` ou `--print-logs` dans un fichier dédié, sans casser le watchdog `silence-watch.sh` qui surveille la sortie normale).
   - À la fin de chaque tentative modèle (succès, silence, quota, erreur, timeout), collecte les fichiers de logs internes d'`opencode` produits, applique le masquage des secrets, et :
     a) les sauvegarde dans la branche `fullrun-logs/*` aux côtés du journal de run (un fichier ou dossier clair par modèle/tentative), pour **tous** les agents ;
     b) affiche un extrait synthétique (ex. dernières lignes / lignes `ERROR`/`WARN`/`timeout`/`status`) dans le log GitHub Actions en cas d'échec, silence ou timeout, toujours masqué contre les secrets.
3. **Garde-fous de rôle stricts par étape/sous-agent** :
   - Vérifie quels agents sont utilisés à chaque étape d'`isa-pipeline.yml` et comment leurs permissions (`opencode/config/opencode.json`, prompts, préflight/post-check dans `_agent-run.yml`) sont appliquées.
   - Assure-toi que **Serena** (plan/architecture/ISA) ne peut pas commiter/pousser de code produit (seulement `ISA.md` / fichiers de plan/doc autorisés, jamais de code source `src/`, `tests/`, etc.), et vérifie la cohérence des autres étapes (`vera`, `build`, `verify`, `max`) pour que chaque étape soit strictement menée par ses sous-agents dédiés.
4. **Tests et vérifications** :
   - Ajoute des tests unitaires dans `opencode/tests/` (et enregistre-les dans `opencode/tests/run-all.sh`) couvrant :
     a) la capture + masquage + archivage des logs internes d'`opencode` dans `_agent-run.yml` ;
     b) le garde-fou empêchant Serena de pousser du code produit et la cohérence des rôles par étape.
   - Lance toute la suite de tests existante (`opencode/tests/run-all.sh`, etc.) et vérifie qu'elle passe à 100 %.
5. Commite proprement sur `fix/internal-logs-and-role-guards`, pousse la branche, et ouvre une PR claire vers `main` (sans la merger) avec les preuves de tests.
