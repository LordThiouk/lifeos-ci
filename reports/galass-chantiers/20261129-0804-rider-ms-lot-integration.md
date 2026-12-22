# Intégration Rider MS + lot — 08:04 Africa/Dakar

**Verdict :** conflits **~13–15** ; Driver **oui** (séparé) ; job **Task** lancé (pas FullRun) — run [46240818500](https://github.com/LordThiouk/lifeos-ci/actions/runs/46240818500) ; tests = en cours.

## Étape 1 — Lecture seule

### a) Conflits `git merge-tree` (lot `cc65dbc` ← MS `303f027`)
**N ≈ 13–15** fichiers `changed in both` :

| Zone | Fichiers |
|---|---|
| frise / itinéraire | `ride_itinerary_timeline.dart`, `multistop_itinerary_test.dart` |
| carte / map | `ride_map_controller.dart`, `poly_line_map.dart` |
| ride_sheet | `multistop_running_sheet_test.dart`, `ride_details_bottom_sheet_widget.dart` |
| stops / MS | `multistop_map_test.dart`, `multistop_pusher_test.dart`, (+ progression), ISA + `fullrun-carry.json` |
| autre | `my_strings.dart`, `ride_details_controller.dart`, `app_location_controller.dart`, `global_driver_model.dart` |
| lot | **0** conflit nommé « lot » |

4 PNG goldens : **pas** en `changed in both` (contenu DIFF entre tips) → copie forcée depuis `303f027` dans le prompt.

### b) Driver besoin d’intégration ?
**OUI** (chantier séparé) — `feat/lot-w2-driver` @ `42a298f` vs MS `feat/multistop-e2e-2026-11-15` @ `a8264c9` : **diverged** ahead 11 / behind 74, **9 fichiers** (timeline, ride_details, ISA multistop, tests stops…).  
**NON requis** pour fermer les 4 goldens Rider (Rider-only).

## Étape 2 — Task (pas FullRun)
| | |
|---|---|
| Workflow | `lifeos-ci` **`task.yml`** |
| Branche cible | `integration/rider-ms-lot-20261129` (créée @ `cc65dbc`, hors lot/MS) |
| Prompt | `prompts:galass/e3-task-rider-ms-lot-integration.md` @ `fullrun-prompts` |
| Model | `opencode/deepseek-v4.1-flash-free` |
| lifeos-ci | **public** → billing runner OK attendu ; Rider privé via token |

## Règles
Lot `cc65dbc` / driver `42a298f` **intacts** (essai 6). Artemis intégration = GO Papa après essai 6.
