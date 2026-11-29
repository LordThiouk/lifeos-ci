# Serena Rider MS — PLAN + carry : pin client GPS live + fix removeListener (Papa 01:18)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`0c7a0cf`** (post 4 goldens frise). **Plan + carry seulement. Ne pas coder. Ne pas cocher.**

## Contexte produit (Papa)

1. **Pin client** (asset personne F4-33) doit **suivre le GPS en direct** pendant la course — aujourd’hui `syncUserLocationFromAppLocation` ne tourne qu’à l’ouverture (`poly_line_map` / init) ; Decision F4-33 le notait comme limite.
2. **Bug listener animation voiture** : `ride_map_controller.dart` ≈ L199 `_animationController.removeListener(() {});` — callback anonyme ≠ listener enregistré → **ne retire rien**. Corriger en gardant la même référence que `addListener`.
3. **F4-30 HOLD** — conflit avec F4-21. **Ne pas planifier de code F4-30.** **Garder F4-21 tel quel** (arrêt actif distinct, autres estompés+numérotés).

## Travail Serena

1. Lire le code map (`ride_map_controller.dart`, `poly_line_map.dart`, `AppLocationController`) — constater pin non-suivi + `removeListener(() {})`.
2. ISATool **append** Decisions : plan concret (fichiers, API `updateUserLocation` / listener AppLocation, fix removeListener, tests unit à prévoir, **pas F4-30**).
3. Si un ISC existant couvre déjà le suivi GPS live du pin : le nommer. Sinon proposer **enfant stable** (ex. ISC-F4-33.1) dans le plan — **ne pas** créer/cocher d’ISC dans ce job sauf si le workflow Serena l’exige pour le carry (préférer Decisions + claim ouverte documentée).
4. **Carry neuf** tip `0c7a0cf` : étapes 1–3, `exportCarry`, `FullRunPreflight --start-step build --chain-phase build --details` → `exit: 0` / `got: build`. Clé CI existante uniquement.
5. Commit carry auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. **STOP** (Forge = job suivant).

## Interdit

Code produit · coche ISC · F4-30 · regen goldens · Artemis · merge · main · SOS v1 · toucher F4-21

## Anti-claims

Un job. Plan + carry. Forge GPS/listener après proveStart vert.
