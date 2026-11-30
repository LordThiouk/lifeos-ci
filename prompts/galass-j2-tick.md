# J2 tick — Galass_Rider multistop (F4-28, F4-29, F4-34)
Repo: Galass_Rider, branche integration/rider-ms-lot-20261129. ISA: MEMORY/WORK/20261006-galass-rider-multistop/ISA.md.
Preuves déjà produites (ne PAS rejouer les tests) : SHA testé 078bd9239d924e219a8a914b1e612e77e411e922, fichiers MEMORY/WORK/20261006-galass-rider-multistop/_ephemeral/EV-j2-20261130/{F4-28,F4-29,F4-34}.txt sur la branche evidence/j2-rider-20261130 (PR #36).
1. Vérifie que 078bd923 est ancêtre de HEAD (git merge-base --is-ancestor 078bd9239d924e219a8a914b1e612e77e411e922 HEAD). Sinon : stop, aucune case.
2. Sauve la liste des ID ISC de l'ISA (avant).
3. Avec ISATool uniquement, coche F4-28, F4-29, F4-34 ; preuve = « SHA 078bd923 + EV-j2-20261130/<ID>.txt (PR #36) ». Ne touche pas F4-31 (non prouvé).
4. ISATool verify, puis compare la liste d'ID avant/après (identique attendu).
5. Commit « chore(isa): J2 rider MS ticks F4-28 F4-29 F4-34 » sur cette branche. Pas de push main, pas de merge, pas de force-push.
Doute = stop, ne coche pas. Dernière ligne exacte : J2 RESULT: <n> ticks
