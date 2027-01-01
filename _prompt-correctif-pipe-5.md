# Correctif pipeline lifeos-ci — passe 5 : job raw-tests sans outils d'archivage

## Contexte
- Dépôt LordThiouk/lifeos-ci, branche `fix/pipe-correctifs-2027-01-01` (PR #143). La passe 4 (commit 0d529e0) a séparé les tests bruts dans un job `raw-tests` suivi d'un job `finalize` dans `.github/workflows/_agent-run.yml`.
- Premier vrai essai (run 53174844161, PR antenly #105, F2 Silas, 18:51 Dakar) : Silas verdict=PASS ; job raw-tests : 3 commandes, 3 réussies, porte PASS ; puis l'archivage privé du journal raw-tests a échoué (`archive-impossible`, code 5 = chiffrement impossible) car le job raw-tests n'installe ni gitleaks ni age (le job opencode les installe). `finalize` a alors écrit BLOCK « tests bruts en échec » sur verify/ISA/F2/silas (commit d4ec5cf) : raison fausse.

## À faire
1. Installer dans le job `raw-tests` les mêmes outils d'archivage que le job opencode (age, gitleaks, toute dépendance du script d'archive), de la même manière (versions/sommes de contrôle identiques).
2. Dans `finalize` : distinguer l'échec d'archivage de l'échec des tests. Si tests + porte = PASS et que seul l'archivage échoue, le verdict reste celui du relecteur combiné à la porte (PASS possible) avec une mention explicite « archive raw-tests impossible » ; jamais « tests bruts en échec ». (Garder le BLOCK si tests ou porte en échec, ou si limite atteinte.)
3. Test automatisé couvrant ce cas (archivage KO + tests OK) dans `opencode/tests/` ; ShellCheck, actionlint et run-all verts ; donner les compteurs.
4. Ne jamais toucher `models.txt`, `tools/annotation-clips`, `tools/engine-bench`. Commits sur cette branche uniquement, push normal, pas de force-push, pas de merge. Supprimer ce fichier prompt dans le dernier commit. Faire des commits intermédiaires dès qu'un morceau est vert.
