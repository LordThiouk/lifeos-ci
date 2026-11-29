# Serena Rider MS — PLAN + carry : F4-30 gagne sur F4-21 (Papa 04:40)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`83587a2`** (close-out carte GPS). **Plan + carry seulement. Ne pas coder. Ne pas cocher de preuve Forge.**

## Décision produit (Papa 04:40 — non négociable)

**F4-30 GAGNE sur F4-21.** Sur la carte Rider pendant la course : afficher le **trajet actuel** (le prochain lieu), comme sur le Driver, **sans les pins des autres arrêts**.

- Le regen frise 01:18 est validé (Option A) — **ne pas** toucher aux goldens.
- ISC-F4-33.1 et ISC-F4-32.1 restent **tels quels** (pin GPS live + listener) — **aucune** réécriture, aucun untick.
- SOS en pause — ne pas planifier de code SOS / golden SOS.
- Si un golden de carte **doit** changer pour F4-30 : le **nommer** dans Decisions et **STOP** (attendre OK Papa) — ne pas régénérer.

## Travail Serena (ordre strict)

### 1) Réécrire ISC-F4-21 (pas seulement décocher)

Le critère actuel F4-21 (« arrêt actif mis en avant ; autres estompés et numérotés ») **contredit** F4-30. Via ISATool **replace** (pas d’édition manuelle du markdown, **interdit `ISATool help`**) :

- Réécrire le texte de **ISC-F4-21** pour qu’il **ne contredise plus** F4-30.
- Piste produit compatible : F4-21 porte désormais le **contrat sheet/bandeau** (compteur / leg / libellé du prochain lieu) **sans** exiger que tous les pins d’arrêts restent visibles sur la carte ; la carte = F4-30.
- Si F4-21 est déjà `[x]` : après rewrite, **décoche** via ISATool untick **seulement** si le nouveau texte n’est plus prouvé par l’ancien code (sinon documenter que le claim sheet reste prouvé et laisser `[x]`). Décision dans Decisions.

### 2) Définir F4-30 — un ISC = un comportement (vérifiable)

Créer via ISATool **append** (claims) des ISC stables, textes falsifiables, **sans cocher** :

| ISC proposé | Comportement (1 claim = 1 comportement) |
|---|---|
| **ISC-F4-30** | Pendant `RIDE_RUNNING` avec ≥1 arrêt intermédiaire ouvert : la carte affiche le **prochain lieu** (pin + polyline du leg courant vers ce lieu). |
| **ISC-F4-30.1** | Les pins des **autres** arrêts intermédiaires (non courants) sont **absents** de la carte (pas estompés : absents). Pickup/destination/chauffeur/pin client inchangés hors périmètre. |
| **ISC-F4-30.2** | Après `markStopCompleted` / `STOP_COMPLETED` du stop courant : la carte **bascule** vers le prochain arrêt ouvert (nouveau leg). |
| **ISC-F4-30.3** | Cas **dernier** arrêt intermédiaire terminé : leg = **destination finale** (plus de pin d’arrêt intermédiaire). |
| **ISC-F4-30.4** | Cas **sans** arrêt intermédiaire : carte = destination finale uniquement (comportement single-stop inchangé). |

Ajuste les IDs si collision (enfants stables `ISC-F4-30.N` — **jamais** renommer un ISC existant hors F4-21 rewrite). Texte canonique = Decisions datées Papa 04:40.

### 3) Plan code (pour le Forge suivant — ne pas coder ici)

Dans Decisions, plan concret :

- Fichiers : `ride_map_controller.dart` (`getMarkers` / leg courant), évent. polyline / `poly_line_map.dart`.
- Alignement Driver : même sémantique « prochain lieu seulement » (lecture seule Driver OK).
- Tests unit Flutter **3.44.8** rouge→vert à prévoir (markers count, id du prochain stop, bascule, dernier→dest, single-stop).
- **Aucun** `--update-goldens`. Si golden carte diverge : lister le PNG + % + attendre Papa.

### 4) Carry frais (obligatoire — le nombre d’ISC change)

Après rewrite F4-21 + création des ISC F4-30* :

1. `exportCarry` étapes 1–3 au tip courant.
2. Vérifier :
   ```bash
   bun ~/.claude/LIFEOS/TOOLS/FullRunPreflight.ts \
     --isa MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
     --start-step build --chain-phase build --details
   ```
   → `exit: 0`, `got: build`. Sinon corriger et re-signer (clé CI existante uniquement, jamais recréer).
3. Commit auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. **STOP** (Forge = job suivant).

## ISATool — commandes exactes autorisées (exemples ; adapter ids/textes)

```bash
# Lire
ISATool show --isa MEMORY/WORK/20261006-galass-rider-multistop/ISA.md --claim ISC-F4-21

# Réécrire F4-21 (texte compatible F4-30)
ISATool replace --isa MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --claim ISC-F4-21 \
  --text 'ISC-F4-21: <NOUVEAU TEXTE COMPATIBLE F4-30, falsifiable, sheet/bandeau — pas pins multi-arrêts sur carte>.'

# Append Decisions
ISATool append --isa MEMORY/WORK/20261006-galass-rider-multistop/ISA.md --section Decisions \
  --text '**2026-11-29 — Papa 04:40 F4-30 gagne sur F4-21.** …'

# Append claims F4-30 (une commande par ISC, textes finaux = tableau §2)
ISATool append --isa MEMORY/WORK/20261006-galass-rider-multistop/ISA.md --section Claims \
  --text '- [ ] ISC-F4-30: …'
ISATool append --isa MEMORY/WORK/20261006-galass-rider-multistop/ISA.md --section Claims \
  --text '- [ ] ISC-F4-30.1: …'
# … 30.2, 30.3, 30.4

# Untick F4-21 SEULEMENT si le nouveau texte n’est plus prouvé
# ISATool untick --isa MEMORY/WORK/20261006-galass-rider-multistop/ISA.md --claim ISC-F4-21 --reason '…'
```

**Interdit : `ISATool help`.** Pas de tick preuve Forge dans ce job.

## Interdit

Code produit · regen goldens · Artemis · merge · main · SOS v1/v2 · toucher ISC-F4-33.1 / ISC-F4-32.1 · `ISATool help` · essai 5 · `_agent-run.yml` / `test.yml`

## Anti-claims

Un job. Plan + rewrite F4-21 + claims F4-30* + carry `got:build`. Forge code = job suivant après tip carry.
