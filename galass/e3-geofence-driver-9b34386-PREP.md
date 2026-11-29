# Géofence Driver — PREP UNIQUEMENT (Papa 07:01)

**NE PAS DISPATCHER** tant que Papa n’a pas donné **GO explicite** après essai 5.

## Objectif
Prouver les seuils géofence staging avec l’APK Driver tip **`9b34386`** (pas store / pas main) :
- ≤500 m → accepté
- >500 m → `stop_too_far`
- ping Driver >15 min → `driver_location_unknown`

## Inputs (prêts)

| Champ | Valeur |
|---|---|
| Driver tip | `9b34386` (`chore(release): 1.1.1+53`) |
| APK | Builder depuis ce tip — **interdit** APK store |
| Staging | tip backend `9a6f2e78` (après smoke A vert) |
| Seuils | 500 m / 15 min (inchangés) |

## Preuve attendue
Captures + logs API (`stop_too_far` / `driver_location_unknown`) + tip APK.  
Coches **uniquement** via FullRun verify → ISATool (jamais à la main).
