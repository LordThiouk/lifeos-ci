# Goldens Rider — lot `cc65dbc` vs MS `303f027` (Papa 07:51)

**Verdict : NON.** `feat/lot-w2-rider` @ **`cc65dbc`** ne contient **pas** le code MS qui produit les 4 images validées (option A) @ tip **`303f027`**.

Décision Papa : les 4 PNG validés sur branche Rider **multistop** tip `303f027` sont la référence. Pas de regen manuelle sur lot. Ne pas toucher `feat/lot-w2-rider` tant que l’essai 6 (`46239566363`) tourne.

## Fichiers de référence (Papa)

| Golden PNG | Test |
|---|---|
| `course_en_cours_simple.png` | `test/goldens/rider/rider_ride_sheet_golden_test.dart` |
| `course_terminee.png` | idem (arrêts passés barrés = accepté) |
| `course_en_cours_f427_2_arrets.png` | idem |
| `course_en_cours_f427_3_arrets.png` | idem |

## Preuves lecture seule

| Preuve | lot `cc65dbc` | MS `303f027` |
|---|---|---|
| Ancestry | branches **divergées** (~172 ahead lot / ~149 ahead MS) | tip option A |
| `navigateCurrentLegOnly` (F4-30) | **0** | 9 |
| `driverAnimationListener` (GPS / listener) | **0** | 7 |
| `ISC-F4-30` (sources clés) | **0** | 13 |
| `rideItineraryEntries` / ISC-F4-27 | présent (partiel) | présent |
| PNG `course_en_cours_simple.png` (historique) | tip `8c25dbb` (copie main, 28/11) | tip `0c7a0cf` (regen Flutter 3.44.8, 29/11 01:15) |
| Blobs 4 PNG + `ride_map_controller` / `poly_line_map` / frise | **DIFF** | référence Papa |

## Conclusion
Lot a une frise **partielle** (F4-27 côté tests/itinerary), **pas** la stack MS F4-30 + pin GPS + listener fix qui rend les images validées. Porter les PNG / le code sur lot = étape suivante **après** fin essai 6 (mini-prompt job, pas à la main).

## État runs
- Essai 6 [46239566363](https://github.com/LordThiouk/galass-emu-actions-pub/actions/runs/46239566363) : ne pas toucher SHA lot tant qu’en vol.
