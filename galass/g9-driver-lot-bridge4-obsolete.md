# ISATool only — Driver lot, Bridge-4 (SMS retiré 27/11, miroir backend)

Dépôt Galass_Driver, branche integration/driver-ms-lot-20261129. ISA : MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md. 4 opérations ISATool max.

Contexte : miroir exact du job équivalent sur Galass_backend (même décision Papa 27/11 : flux SMS one-step retiré). Bridge-4 ici (l.63) = "le SMS de validation part quand l'admin valide et le Driver reçoit le nouveau statut au rafraîchissement".

À faire :
1. `ISATool replace` sur Bridge-4 (l.63) : "OBSOLÈTE — flux SMS retiré, décision Papa 27/11 (miroir Galass_backend)", case [x].
2. `ISATool append --section Decisions` : note datée 2026-12-01.
3. `ISATool append` critère enfant `Bridge-4.1` : "Bridge-4.1: le Driver voit son nouveau statut (validé) au rafraîchissement de l'écran après validation admin, sans SMS. [app: Driver · classe: correctif dû · preuve: flutter test sur l'écran/état concerné ou run Artemis 46399940585]" — non cochée.
4. Si un flutter test existe déjà prouvant que l'écran Driver reflète le statut après un refresh/pull (sans dépendre d'un SMS reçu) → `ISATool tick Bridge-4.1` avec preuve. Sinon laisse ouverte.

`ISATool verify` après chaque écriture. IDs avant/après. Pas de push vers main.

Sortie /tmp/task_done.md : 1re ligne JSON {"status":"pass"} ou {"status":"fail"}. Puis 4 lignes.
