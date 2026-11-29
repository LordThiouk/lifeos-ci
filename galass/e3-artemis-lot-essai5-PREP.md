# Artemis essai 5 LOT — PREP (Papa GO 07:01)

**État 07:07 :** GO Papa reçu, mais **étape A (smoke) STOP** — billing GH. **Ne pas dispatcher** tant que A n’est pas vert + re-GO si besoin.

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
| PR emu #19 | **pas de merge** |

## Scénario harnais
- Lot L1→L6 (P0_LOT caméra/KYC)
- **Géofence** staging : ≤500 m OK ; >500 m → `stop_too_far` ; ping Driver >15 min → `driver_location_unknown` (seuils inchangés)
- Un seul run ; pas de cancel ; pas de deploy/smoke pendant l’essai

## APK exact à installer (téléphone Papa, pas main)

| App | Tip git | Télécharger depuis |
|---|---|---|
| Rider | `feat/lot-w2-rider` **`cc65dbc`** | Artifacts run Artemis essai 5 → `apk/rider/app-debug.apk` |
| Driver | `feat/lot-w2-driver` **`42a298f`** | Idem → `apk/driver/app-debug.apk` |

Interdit : APK `main` / store / tip MS. Attendre fin step Build APK du **même** run.

## Pendant l’essai — checklist téléphone Papa (ordre court)

1. **ISC-50** — login + OTP Rider puis Driver → 4 captures.  
2. **ISC-22** — repro écran inscription/KYC qui ne rafraîchit pas → capture avant + log.  
3. **ISC-80** — Driver hors ligne → reboot → install -r → toujours hors ligne.  
4. **ISC-81** — offre : compte à rebours t0 vs `offer_timeout` → capture + logcat.  
5. **ISC-82** (+82.1) — 1 dispatch → 1 seule surface acceptation.  
6. **ISC-83** — Rider carte 20 A/R → logcat sans FATAL.  
7. **ISC-83.2** — `noDriver` → écran FR.  
8. **ISC-84** — cash → UI paiement ≤ 5 s sans rouvrir.  
9. **F10 / Bridge-B7** (si staging MS dispo) — course multi-arrêts ; captures carte+sheet ; dumpsys si push 61.x.

## ISC Artemis ferme / ne ferme pas
Ferme : 21…21.3, 85 capture, 21.4 partiel ; 22/22.1 ssi L5 réel.  
Ne ferme pas : 50, 80–84 (téléphone), Bridge-1/2/4, merges.  
Coches **uniquement** FullRun verify → ISATool.
