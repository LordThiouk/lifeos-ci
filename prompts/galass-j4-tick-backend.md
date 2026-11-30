# Tick galass-j4-tick-backend — Galass_backend
Repo Galass_backend, branche integration/ms-lot-20261129. ISA : MEMORY/WORK/20261006-galass-regression-multistop/ISA.md.
Preuves déjà produites (NE PAS rejouer les tests) : SHA b09a09d316967b036023ba94a46927e2a6991e24, fichiers `MEMORY/WORK/20261006-galass-regression-multistop/_ephemeral/EV-j3j5-20261130/<préfixe>-<ID>.txt` sur la branche evidence/j3j5-20261130.
1. git fetch origin +refs/heads/integration/ms-lot-20261129:refs/remotes/origin/integration/ms-lot-20261129 puis git merge-base --is-ancestor b09a09d316967b036023ba94a46927e2a6991e24 origin/integration/ms-lot-20261129. Si non : stop, aucune case.
2. Sauve la liste des ID ISC de l'ISA (avant).
3. Avec ISATool uniquement, coche : ISC-23 (J3-ISC-23.txt), ISC-45 (J3-ISC-45.txt), ISC-45.1 (J3-ISC-45.1.txt), ISC-22.4 (J4-ISC-22.4.txt), ISC-24.1 (J4-ISC-24.1.txt), ISC-24.2 (J4-ISC-24.2.txt), ISC-39 (J4-ISC-39.txt). Preuve pour chacune = « SHA b09a09d3 + EV-j3j5-20261130/<fichier de l'ID> (evidence/j3j5-20261130) ». Une case déjà cochée : seulement ajouter la preuve. Ne touche à aucun autre ID.
4. ISATool verify, puis compare la liste d'ID avant/après (identique attendu).
5. Commit « chore(isa): galass-j4-tick-backend ticks » sur integration/ms-lot-20261129. Pas de push main, pas de merge, pas de force-push.
Doute = stop, ne coche pas. Ne relis pas ce prompt en boucle : une fois le commit fait, écris la dernière ligne et termine.
Dernière ligne exacte : galass-j4-tick-backend RESULT: <n> ticks
