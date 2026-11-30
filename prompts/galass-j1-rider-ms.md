# Tâche : galass-j1-rider-ms — rétablir ISC-F4-31 et ISC-F4-34, décochés

Dépôt : LordThiouk/Galass_Rider
Branche déjà poussée (travaillée telle quelle) : `integration/rider-ms-lot-20261129`
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`

## Objectif
Avec ISATool uniquement (2 opérations `append`), réinsérer ISC-F4-31 et ISC-F4-34 **DÉCOCHÉS**, texte exact repris de `origin/feat/multistop-e2e-2026-11-15` (lignes 259 et 269), seuls les `[x]` d'origine deviennent `[ ]`. Aucun tick. Bridge-B7 reste ouvert, ne pas le toucher.

## Interdit
- Aucune édition à la main de l'ISA, aucun autre fichier, aucun code.
- Aucun `tick`, aucun `untick`, aucun `human-tick`.
- Jamais de push sur main/master, jamais de force-push, jamais de merge, jamais de suppression de branche, jamais de déploiement.
- N'affiche jamais de token, de passphrase, ni d'adresse du staging.
- Recherches : exclure `node_modules`, `.git`, `dist`, `build`. Arrête-toi après deux recherches vides.

## Outil
Utilise `LIFEOS/TOOLS/ISATool.ts` du clone lifeos de référence, lancé avec `bun`.
`append` ajoute à la fin de la section de niveau `##` indiquée (juste avant la section `##` suivante). Cible : `--section "Features"` (la section `## Features` de cette ISA, qui se termine avant le premier `## Decisions`).

Pour les textes longs, écris chaque critère dans un fichier temporaire et passe `--file` (évite les problèmes de quoting avec `--text`).

## Marche à suivre
1. `git rev-parse HEAD` et `git status`. Note le SHA de départ.
2. Lance `bun <ISATool> verify <ISA>`. S'il échoue : NE FAIS RIEN, écris l'erreur exacte dans le rapport, arrête-toi.
3. Contrôle que ISC-F4-31 et ISC-F4-34 sont bien absents des lignes de critères (`- [ ]` / `- [x]` dans Features). S'ils sont déjà présents : ne les ajoute pas une seconde fois, rapporte-le, arrête-toi.
4. Opération 1 — append ISC-F4-31 DÉCOCHÉ. Le texte ci-dessous est le texte exact de la ligne 259 de feat, avec `[x]` remplacé par `[ ]` uniquement :

```
- [ ] ISC-F4-31 (2026-11-23, leg Vera) : la planche couvre `RIDE_ACTIVE` (course acceptée, chauffeur pas encore arrivé) — un golden `course_active_avant_prise_en_charge.png` existe et le contrat y asserte SOS présent, aucune animation de recherche (décision option B, Papa 2026-11-25 — aucun CTA de prise en charge côté client). Raison : l'écart d'ISC-F4-28 (« le SOS a disparu ») n'est pas situable — le contrat passe en RUNNING sur `main` **et** sur la branche, et `RIDE_ACTIVE` est le seul état de course non capturé. Falsifier: aucun golden ACTIVE dans `test/goldens/rider/`, ou contrat vert sur un état qui n'est pas ACTIVE. Verifier class: test (golden widget). [app: Rider · classe: trou de planche · preuve: golden]
```

Commande : `bun <ISATool> append <ISA> --section "Features" --file <fichier contenant exactement ce texte>`

5. Opération 2 — append ISC-F4-34 DÉCOCHÉ. Texte exact de la ligne 269 de feat, `[x]` → `[ ]` uniquement :

```
- [ ] ISC-F4-34 (2026-11-25, Papa ; affinée 2026-11-26 : C+B) : **Deux alertes client distinctes par course, chacune one-shot par `ride_id`+type, qui coexistent (B puis C) : (C) au Pusher `pick_up` (chauffeur a appuyé sur prise en charge), type `pick_up` ; (B) « arrive bientôt » via geofence sur `live_location` (position F4-32), type `arriving_soon`. Un doublon du même type ne re-alerte pas ; les deux types pour la même course sont attendus. Aucun événement backend `driver_arrived` (option A écartée).** Existant aujourd'hui : le Pusher `pick_up` (émis par `POST driver/rides/start/{id}` côté Driver, cf. ISA Driver `20261002-galass-driver-dispatch-f4/ISA.md:342`) est bien routé (`global_pusher_controller.dart:22`) mais ne fait qu'un refresh sans son/vibration/notification locale (`pusher_ride_controller.dart:106-108`) ; `driver_assigned` est le seul event qui joue l'audio + vibre (`pusher_ride_controller.dart:180-183`), et il précède l'arrivée. Manque : aucun event d'arrivée (`driver_arrived` ou équivalent) n'est géré dans Rider (aucun case, aucun champ dédié dans `pusher_event_response_model.dart`), et `push_notification_service.dart:126-181` affiche chaque FCM `onMessage` avec `message.hashCode` sans dédoublonnage par course/type → deux pushes backend = deux bannières. Le signal in-app est donc one-shot par `ride_id`+type : (C) `pick_up` et (B) `arriving_soon` sont deux alertes distinctes qui coexistent pour une même course ; seuls les doublons du même couple `ride_id`+type sont supprimés. Le push FCM suit la même règle de dédup `ride_id`+type. [app: Rider + backend/Pusher · classe: produit manquant + doublon à prévenir · preuve: test unit séquence (B puis C = 2 alertes de types différents ; doublon du même type = no-op ; nouveau ride = ré-alerte ; hors geofence silencieux) + e2e device] Falsifier: doublon du même type pour le même `ride_id` (deux bannières pour `arriving_soon` ou pour `pick_up`), zéro alerte sur `pick_up` ou sur `arriving_soon`, une seule alerte au total quand B et C surviennent, ou dédup non clée par `ride_id`+type (une course suivante n'alerte plus).
```

Commande : `bun <ISATool> append <ISA> --section "Features" --file <fichier contenant exactement ce texte>`

6. Relance `bun <ISATool> verify <ISA>`. S'il échoue : ne commit pas, rapporte l'erreur, arrête-toi.
7. Un seul commit, message exact : `chore(isa): J1 restore F4-31 F4-34`
   L'enveloppe CI poussera le commit en fast-forward.

## Rapport final (obligatoire)
- SHA de départ et SHA du commit d'écriture (s'il y a eu commit)
- résultat de `verify` avant et après
- progression `progress:` avant et après (attendu : le dénominateur augmente de 2, le numérateur reste identique ; ISATool recalcule `progress` tout seul à l'écriture)
- confirmation : ISC-F4-31 et ISC-F4-34 sont présents et décochés ; aucun autre ID ajouté ou retiré ; aucune case déjà cochée n'a été décochée ; Bridge-B7 n'a pas été modifié
- pour chaque opération : OK ou l'erreur exacte
