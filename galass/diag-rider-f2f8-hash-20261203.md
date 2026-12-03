# DIAGNOSTIC LECTURE SEULE — hash F2+F8 Rider (a31c7445 vs 096b44a2)

Dépôt `Galass_Rider`, branche `integration/rider-ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`, feature `F2+F8`.

Tu ne modifies RIEN dans le dépôt : ni fichier suivi, ni commit, ni push, ni ISA, aucun `ISATool` en écriture, aucun `.fullrun`. Tu ne touches jamais `MEMORY/WORK/20261006-galass-rider-multistop/`. Pas de flutter, pas de test. Tu n'écris que `/tmp/task_done.md`. Seuls `git worktree add --detach` (dans `/tmp`) et des lectures sont autorisés ; supprime les worktrees à la fin (`git worktree remove --force`).

Question : le hash `isa-features.sh hash` de F2+F8 vaut `4279bba4f6c5b4768519e37ffa6a5cbb480dd0f0afe89b1a7ce722fd7a83bea5` à `a31c7445` (SHA signé, calculé par fr-sign-verify) mais Max a observé `0791d58b…` à `096b44a2` (HEAD, commit qui ne touche que `fullrun-carry.json`). Quelle entrée du hash diffère, et pourquoi ?

À faire, sorties BRUTES collées intégralement (aucun résumé à la place d'une sortie) :
1. `git rev-parse HEAD` ; `git status --porcelain` ; `git config --get core.autocrlf` ; `cat .gitattributes` (si présent) ; `git diff --stat a31c7445 096b44a2` (attendu : le seul carry).
2. `git worktree add --detach /tmp/wt-a a31c7445` et `git worktree add --detach /tmp/wt-b 096b44a2`.
3. Pour chacun de `/tmp/wt-a`, `/tmp/wt-b` et `.` (arbre de travail courant du job) : `T=/opt/lifeos-ci-tools/opencode/isa-features.sh` ; `bash $T hash <ISA du même arbre> --feature F2+F8 --repo <arbre>` ; `sha256sum <ISA>` ; `bash $T files <ISA> --feature F2+F8`.
4. Pour chacun des 3 arbres, trace des entrées : `bash -x $T hash <ISA> --feature F2+F8 --repo <arbre> 2>&1 | grep -E "hash-object|rev-parse --verify|progress:"` ; colle la sortie. Puis, pour chaque chemin listé par `files` : `git -C <arbre> hash-object <arbre>/<chemin>` et `git -C <arbre> rev-parse --verify --quiet HEAD:<chemin>` (ou « absent »), pour le comparer entre arbres.
5. Compare les 3 jeux d'entrées (`diff`) : liste EXACTEMENT les entrées (chemin ou `progress:<ISC>`) qui diffèrent entre `/tmp/wt-a` et `/tmp/wt-b`, et entre `/tmp/wt-a` et `.`. `fullrun-carry.json` figure-t-il dans `files` ? Dis-le.
6. Cause exacte : cite fichier:ligne de `/opt/lifeos-ci-tools/opencode/isa-features.sh` (avec `nl -ba`, lignes de `cmd_hash` et de `feature_files`/`extract_paths`/`feature_isc_states` concernées). Si tu ne peux pas la déterminer, écris « non déterminée » : n'invente rien.

Sortie : `/tmp/task_done.md`, 1re ligne EXACTEMENT `{"status":"pass"}` (diagnostic complet avec sorties brutes) ou `{"status":"fail"}`, puis les sorties brutes, PROUVÉ vs INTERPRÉTÉ, dernière ligne `VERDICT: PASS` ou `VERDICT: BLOCK` cohérente avec la première.
