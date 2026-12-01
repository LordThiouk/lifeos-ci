# ISATool only — Backend lot, Bridge-4 (SMS retiré 27/11)

Dépôt Galass_backend, branche integration/ms-lot-20261129. ISA : MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md. 4 opérations ISATool max.

Contexte (déjà dans l'ISA) : décision Papa 27/11 a retiré tout le flux SMS one-step (ISC-10/10.1-10.3, ISC-11/11.1-11.3 déjà "retiré"). Aujourd'hui le chauffeur est validé en deux actions séparées (`ManageDriversController::verificationApprove` l.173 puis `vehicleApprove` l.194) **sans SMS**. Papa confirme (01/12) : Bridge-4 doit être marquée OBSOLÈTE et réécrite.

À faire :
1. `ISATool replace` sur la ligne Bridge-4 actuelle (l.108) : passer son texte en "OBSOLÈTE — flux SMS retiré, décision Papa 27/11 (voir ISC-11.x)", case cochée [x] (obsolète = fermé, pas un vrai critère à prouver).
2. `ISATool append --section Decisions` : note datée 2026-12-01 expliquant le retrait + référence ISC-11.x.
3. `ISATool append` un nouveau critère enfant stable `Bridge-4.1` (jamais renuméroter l'original) : "Bridge-4.1: quand l'admin valide un Driver (verificationApprove + vehicleApprove), le Driver voit son nouveau statut au rafraîchissement de l'écran, sans SMS. [app: backend+Driver · classe: correctif dû · preuve: test automatique vert au SHA d'intégration ou run Artemis 46399940585]" — case NON cochée au départ.
4. Vérifie si une preuve existe déjà sur cette branche (PHPUnit sur verificationApprove/vehicleApprove + statut retourné, ou test Driver qui lit le statut après refresh). Si oui et vert → `ISATool tick Bridge-4.1` avec la preuve citée. Si non → laisse Bridge-4.1 ouverte, ne force rien.

`ISATool verify` après chaque écriture. Contrôle IDs avant/après. Pas de push vers main.

Sortie /tmp/task_done.md : 1re ligne JSON {"status":"pass"} ou {"status":"fail"}. Puis 4 lignes : ce qui a été écrit, Bridge-4.1 cochée ou non, PROUVÉ vs INTERPRÉTÉ.
