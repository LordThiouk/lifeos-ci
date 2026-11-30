# Tick galass-j5-tick-driver — Galass_Driver
Repo Galass_Driver, branche integration/driver-ms-lot-20261129. ISA : MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md.
Preuves déjà produites (NE PAS rejouer les tests) : SHA 3f24e4e, fichiers `MEMORY/WORK/2026-11-22-galass-driver-lot-client/_ephemeral/EV-j3j5-20261130/<préfixe>-<ID>.txt` sur la branche evidence/j3j5-20261130.
1. git fetch origin +refs/heads/integration/driver-ms-lot-20261129:refs/remotes/origin/integration/driver-ms-lot-20261129 puis git merge-base --is-ancestor 3f24e4e origin/integration/driver-ms-lot-20261129. Si non : stop, aucune case.
2. Sauve la liste des ID ISC de l'ISA (avant).
3. Avec ISATool uniquement, coche : ISC-22 (J5-ISC-22.txt), ISC-22.1 (J5-ISC-22.1.txt). Preuve pour chacune = « SHA 3f24e4e + EV-j3j5-20261130/<fichier de l'ID> (evidence/j3j5-20261130) ». Une case déjà cochée : seulement ajouter la preuve. Ne touche à aucun autre ID.
4. ISATool verify, puis compare la liste d'ID avant/après (identique attendu).
5. Commit « chore(isa): galass-j5-tick-driver ticks » sur integration/driver-ms-lot-20261129. Pas de push main, pas de merge, pas de force-push.
Doute = stop, ne coche pas. Ne relis pas ce prompt en boucle : une fois le commit fait, écris la dernière ligne et termine.
Dernière ligne exacte : galass-j5-tick-driver RESULT: <n> ticks
