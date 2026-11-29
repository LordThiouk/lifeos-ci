# Artemis essai 5 LOT — PREP UNIQUEMENT (Papa 06:00)

**NE PAS DISPATCHER** tant que :
1. Nix a redéployé staging sur `staging/ms-lot-plus-19-20261129`
2. Papa a donné **GO explicite** pour le lancement

## Inputs (prêts à coller)

| Champ | Valeur |
|---|---|
| workflow | `artemis-staging-e2e.yml` @ tip emu **`0d3c0cb`** (`cursor/e2e-lot-l5-admin-wire-e410`) |
| `lane` | `b` |
| `scenario` | `lot` |
| `rider_ref` | `feat/lot-w2-rider` @ **`cc65dbc`** |
| `driver_ref` | `feat/lot-w2-driver` @ **`42a298f`** |
| `model` | `opencode/deepseek-v4.1-flash-free` |
| `harness_only` | `false` |
| repo | `LordThiouk/galass-emu-actions-pub` |
| ref workflow | `cursor/e2e-lot-l5-admin-wire-e410` (tip `0d3c0cb` : `swangle_indirect` + `boot-diag-pre.sh` + `-camera-back virtualscene`) |

## Scénario à couvrir

### A) Lot L1→L6 (existant P0_LOT)
Caméra / KYC / parcours lot standard du harnais.

### B) Géofence arrêts (ajout Papa 06:00) — staging
Seuil **500 m** et ping **15 min** (ne pas changer) :
1. Driver envoie un ping position via l’app (dernier ping = source de vérité).
2. Arrêt à **≤ 500 m** du ping → confirmation OK (pas `stop_too_far`).
3. Arrêt à **> 500 m** → `stop_too_far` (refus / message attendu).
4. Ping Driver **> 15 min** → `driver_location_unknown` (pas de confirmation arrêt).
5. Consigne : preuves = log API + captures UI Rider/Driver + horodatage ping.

## ISC attendus fermables par essai 5 (lot)

| ISC | Fermable ? | Note |
|---|---|---|
| **ISC-21** | oui (preuve capture caméra) | unit déjà ; Artemis = capture appareil |
| **ISC-21.1** | oui | docs véhicule caméra |
| **ISC-21.2** | oui | permis caméra |
| **ISC-21.3** | oui (partiel) | anti permission — logcat sans FATAL |
| **ISC-21.4** | **en partie** | format/taille ; PHPUnit upload reste backend/Nix |
| **ISC-85** | oui (capture Rider) | unit `[x]` ; preuve appareil ouverte |
| **ISC-22** | **seulement si L5 tourne vraiment** | repro écran inscription |
| **ISC-22.1** | **seulement après 22 + correctif** | pas fermable au seul essai 5 |
| ISC-50 / 80–84 | **non** (téléphone Papa / checklists séparées) | hors essai 5 caméra |
| Bridge-1/2/4 | **non** | admin/backend Nix |

## Anti
Merge · main · deploy · SOS · cancel run WIP · lancer sans GO Papa + Nix staging.
