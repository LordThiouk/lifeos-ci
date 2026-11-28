# Papa 22:28 Africa/Dakar — analyse carte temps réel (lecture seule tip 28a48f9)

## Verdict analyse (aucun code)
| # | Constat | Statut |
|---|---|---|
| 1 | Pin client Rider = one-shot `initState` ; pas de GPS continu | **à corriger** → ISC dédié (ne pas décocher F4-33) |
| 2 | `removeListener(() {})` = no-op ; listeners anim peuvent s’accumuler | **confirmé** |
| 3 | Driver se voit bouger (stream GPS `distanceFilter: 5` → marker) | **OK déjà** |

## Suite (attente OK Papa)
Carry frais → Forge ISC nouveau (GPS client) ± fix anim ; 1 job ; pas merge.
Artemis : voiture approche + pin client + self Driver.
