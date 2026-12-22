# Inventaire ISC ouverts — 06:01 Africa/Dakar (Papa 06:00)

Sources tip : MS Rider `927e9c4` (WIP F4-30) · Lot Rider `cc65dbc` · Lot Driver `42a298f`.  
Légende **ferme** : code · test · Artemis · téléphone · GO Papa · Nix.  
**//** = parallelisable autre branche/dépôt (pas la même branche qu’un job en vol).

> **ISC-61.x** : **aucun claim `[ ]` nommé ISC-61** sur tip MS actuel — checklist téléphone MS = **F10 + Bridge-B7** (+ géofence à prouver Artemis/staging).

---

## A) Multistop Rider — `20261006-galass-rider-multistop`

| # | ISC | Ferme | // | Nix? |
|---|---|---|---|---|
| 1 | **ISC-F4-30…30.4** | code + `flutter test` unit → ticks + close-out ; GO Papa si golden carte | non (branche MS occupée finish) | non |
| 2 | **ISC-F4-20** | code + widget test compteur (après F4-30) | après F4-30 | non |
| 3 | **ISC-F4-26** RETIRÉ | GO Papa / tick décision doc | oui (doc) | non |
| 4 | Remaining F10/F11 / F4-28 écart / F4-29 fixture | téléphone / doc / SOS pause | partiel | non |
| 5 | **Bridge-B7** | Artemis e2e + captures R+D | oui (emu) | staging MS |
| 6 | **F10 revue UI téléphone** | téléphone Papa | — | staging MS |

Intacts : **ISC-F4-33.1**, **ISC-F4-32.1**. F4-21 = contrat **sheet** `[x]` (Serena).

---

## B) Lot Rider — `2026-11-22-galass-rider-lot-client` @ `feat/lot-w2-rider`

| # | ISC | Ferme | // | Nix? |
|---|---|---|---|---|
| 1 | **Bridge-1** | PHPUnit + capture e2e admin→API→Rider | oui (backend) | **oui** admin/staging |
| 2 | **ISC-22** | captures avant + log | avec Driver | staging |
| 3 | **ISC-22.1** | code + test après 22 | après 22 | si L5 admin |
| 4 | **ISC-50** | captures login/OTP avant | avec Driver | non |
| 5 | **ISC-83** | Artemis 20 A/R + logcat | oui (emu) | staging |
| 6 | **ISC-83.2** | Artemis `noDriver` FR | oui (emu) | staging |
| 7 | **ISC-84** | Artemis ≤5 s paiement | oui (emu) | staging |
| 8 | **ANTI-W3B** | meta anti (preuve outil) | — | — |

ISC-85 caméra Rider : **`[x]` unit** ; capture appareil encore due (Artemis essai 5).

---

## C) Lot Driver — `2026-11-22-galass-driver-lot-client` @ `feat/lot-w2-driver`

| # | ISC | Ferme | // | Nix? |
|---|---|---|---|---|
| 1 | **Bridge-2** | photo inscription → admin | oui (backend) | **oui** |
| 2 | **Bridge-4** | SMS validation admin → Driver | oui (backend) | **oui** |
| 3 | **ISC-22 / 22.1** | idem Rider | avec Rider | staging / L5 |
| 4 | **ISC-50** | captures login/OTP | avec Rider | non |
| 5 | **ISC-21…21.4** | code+test + **capture appareil** ; 21.4 partiel PHPUnit | code // ; preuve téléphone | 21.4 upload |
| 6 | **ISC-80** | reboot/update → reste offline | Artemis/téléphone | staging |
| 7 | **ISC-81** | offer_timeout à t0 | Artemis/téléphone | staging |
| 8 | **ISC-82 / 82.1** | 1 surface acceptation | Artemis/téléphone | staging |

---

## Trois classes

### 1) Faisables Artemis (après Nix staging + GO essai 5)
- Lot : **21, 21.1–21.3**, **85** (captures) ; **21.4** en partie ; **22/22.1** seulement si L5 tourne vraiment
- Lot : **83, 83.2, 84** (e2e) ; **80–82** si scénario les couvre
- MS : **Bridge-B7** (+ géofence 500 m / 15 min à ajouter au scénario)

### 2) Faisables Papa téléphone ~10 min
- **ISC-50** (R+D login/OTP) · **80** · **81** · **82/82.1** · **83** · **83.2** · **84** · **22** (repro) · MS **F10** / Bridge-B7 captures

### 3) Bloqués
- **Artemis essai 5** : Nix staging `ms-lot-plus-19` + GO Papa
- **Bridge-1/2/4** : backend/admin Nix
- **ISC-F4-30\*** : Forge finish en vol ; golden carte si demandé → planche Papa
- **SOS / F4-28 écart** : pause
- **Merges / main / deploy** : gel FullRun

---

## Essai 5 Artemis lot — ce qu’il ferme / ne ferme pas

| Ferme (attendu) | Ne ferme pas |
|---|---|
| 21, 21.1, 21.2, 21.3 (+ 21.4 partiel) | 50, 80–84 (checklists téléphone) |
| 85 capture Rider | Bridge-1/2/4 |
| 22 / 22.1 **ssi L5 réel** | merges / F4-30 MS |

---

## Checklists téléphone Papa (3–5 étapes)

### Lot — ISC-50 (Rider + Driver)
1. Installer APK tip lot (pas main).  
2. Ouvrir login → capture.  
3. Aller OTP → capture.  
4. Si écran ≠ hypothèse Decisions → **stop**, ping Cursor.  
5. Preuve : 4 captures (R+D × login+OTP).

### Lot — ISC-80 (Driver)
1. Chauffeur **hors ligne** confirmé.  
2. `adb reboot` (ou force-stop).  
3. Vérifier toujours hors ligne.  
4. `adb install -r` → relancer → hors ligne.  
5. Preuve : REPRODUIT/NON + horodatage + capture état.

### Lot — ISC-81 (Driver)
1. Recevoir une offre staging.  
2. À l’apparition du modal, lire le compte à rebours.  
3. Comparer à `offer_timeout` serveur.  
4. Capture t0 + logcat.  
5. Preuve : OK / écart chiffré.

### Lot — ISC-82 / 82.1 (Driver)
1. Un seul dispatch.  
2. Observer surfaces (CallKit / modal).  
3. Confirmer **une seule** surface.  
4. Double → REPRODUIT + captures ; sinon NON → BUGS.md OBSOLÈTE.  
5. Ne pas accepter avant capture.

### Lot Rider — ISC-83
1. Carte : 20 A/R rapides carte ↔ autre écran.  
2. Aucun FATAL logcat.  
3. Preuve : N=20 + tip APK + extrait logcat.

### Lot Rider — ISC-83.2
1. Déclencher `noDriver` staging.  
2. Capturer écran FR « Aucun chauffeur… ».  
3. Vérifier pas d’EN brut.  
4. Preuve : capture + tip.

### Lot Rider — ISC-84
1. Fin course cash staging.  
2. Sans rouvrir l’écran : chrono événement serveur → UI paiement.  
3. ≤ 5 s.  
4. Preuve : captures + horodatages.

### Lot — ISC-22 (R+D)
1. Écran inscription/KYC « ne se rafraîchit pas ».  
2. Capture **avant** + log.  
3. Identifier app+écran exact.  
4. Preuve : avant ; **pas de code** avant cette repro.

### Multistop — F10 / Bridge-B7 (téléphone)
1. Course multi-arrêts R+D staging MS.  
2. Capturer carte (prochain lieu **après** F4-30) + sheet.  
3. Comparer goldens acceptés ; noter écarts.  
4. Preuve : captures côte à côte ; zéro merge sans PASS + GO Papa.
