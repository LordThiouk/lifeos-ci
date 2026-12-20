Mission : Implémenter et tester sur cette branche `fix/verify-gate-generic` de `LordThiouk/lifeos-ci` le correctif **100 % générique** de la porte `verify` identifié dans le rapport `DIAG-VERIFY-GATE-50646087713.md` (sur la branche `origin/diag/verify-gate-50646087713`).

Règles impératives :
- **100 % générique** : AUCUN nom de produit, AUCUN chemin métier, AUCUNE ISC en dur. Le correctif doit marcher pour tout dépôt qui passe par `lifeos-ci`.
- **Uniquement dans `LordThiouk/lifeos-ci`** : ne touche pas à `LordThiouk/lifeos`.
- **Ne crée pas de PR, ne merge rien, ne pousse pas sur `main`**. Travaille et commite proprement sur `fix/verify-gate-generic` uniquement.
- Vérifie d'abord la suite de tests existante de `lifeos-ci` (`.github/workflows/ci.yml` + `tests/` ou équivalent) pour connaître toutes les vérifications CI qui tournent sur une PR.

Contexte & causes racines à corriger (lis `git show origin/diag/verify-gate-50646087713:DIAG-VERIFY-GATE-50646087713.md` au début) :
1. **`opencode/isa-features.sh`** :
   - Résoudre `--repo` en chemin absolu (ex. `realpath` / `cd ... && pwd`) et hasher `$p` dans `git -C "$REPO_ABS" hash-object "$p"` (supprime le bug du double préfixe `target/target/...` quand `--repo target` est passé en relatif).
   - Retirer le gras `**` avant de tester `ISC-` sur les lignes de critères cochés/ouverts (ex. `- [x] **ISC-1** ...`).
   - Gérer `.jsonl` (avant `.json`) et retirer `<` `>` dans l'extraction de chemins.
   - Ajouter une sous-commande `test-cmds` qui extrait de manière générique les commandes de test déclarées pour la feature dans l'ISA (vérifie le format exact attendu et la compatibilité avec `origin/cursor/*` mentionnées dans le rapport — ne recopie que ce qui est propre, minimal et 100 % générique).
2. **`opencode/verify-raw-tests.sh`** :
   - Supporter `--cmds-file <chemin>` pour lire les commandes depuis un fichier scellé (non modifiable par l'agent) avec validation stricte des commandes autorisées (refuser les commandes dangereuses / injections shell / contournements), tout en préservant une rétrocompatibilité propre si nécessaire.
3. **`.github/workflows/_agent-run.yml` et `.github/workflows/fr-verify-parallel.yml`** :
   - Générer le fichier de commandes scellé avant le lancement de l'agent depuis l'ISA à la base figée, et le passer à `verify-raw-tests.sh` via `--cmds-file`.
   - Passer `--repo` en chemin absolu aux appels `isa-features.sh`.
   - Rendre configurables (avec valeurs par défaut sûres et rétrocompatibles) le budget temps interne, le seuil de silence watchdog et le timeout des tests bruts (`fr-verify-parallel.yml`).
4. **Tests de non-régression** :
   - Ajouter des tests automatisés couvrant :
     a) hash d'empreinte avec `--repo` relatif strictement identique au `--repo` absolu (non vide sur une vraie feature) ;
     b) critères `- [x] **ISC-...**` en gras reconnus ;
     c) chemins `.jsonl` et entre `<...>` extraits proprement ;
     d) sous-commande `test-cmds` + `--cmds-file` sur `verify-raw-tests.sh` (cas valide + refus de commandes dangereuses / fichier vide fail-closed) ;
     e) compatibilité YAML / workflows (`ci.yml` + tests existants).

Avant de conclure :
1. Exécute TOUS les tests unitaires / linters / validations de `lifeos-ci` (tels que définis dans `.github/workflows/ci.yml`) et vérifie 0 échec.
2. Vérifie `git status` et `git diff origin/main --stat` : aucun fichier temporaire, aucun nom de produit ou d'ISC métier en dur, diff propre et minimal.
3. Commite proprement sur `fix/verify-gate-generic` (avec un message de commit clair).
4. Affiche dans ta sortie finale : le hash du commit, les fichiers modifiés, les commandes de test exécutées avec leurs résultats bruts exacts, et un verdict clair.
