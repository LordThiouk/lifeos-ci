# Lecture seule — détail buildGuard (FullRunPreflight --details)

Aucune écriture nulle part. Pas de commit, pas de push, pas de tick/untick, pas de test
exécuté. Une seule commande, puis rapport.

## Étape unique
1. `bun ~/.claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA fourni par isa_path> --start-step verify --chain-phase verify --details`
2. Recopie la sortie JSON complète ainsi que les lignes `[preflight] ...` dans le rapport,
   sans la résumer, sans l'interpréter, sans en tirer de conclusion sur une action à mener.
   Si `build_guard` n'est pas `null`, recopie in extenso son contenu (`reason`, `detail`,
   `counts`, toute liste d'IDs s'il y en a).

## Interdit
Aucune autre commande. Aucun fichier modifié. Aucun `git commit`/`push`. Ne touche à
aucun ISA, aucun carry, aucun code.

## Rapport (`/tmp/task_done.md`)
Première ligne `{"status":"pass"}` (toujours pass si la commande a pu s'exécuter, même si
le résultat du préflight est bloquant — ce job ne fait que lire). Puis la sortie complète,
verbatim, de l'étape 1.
