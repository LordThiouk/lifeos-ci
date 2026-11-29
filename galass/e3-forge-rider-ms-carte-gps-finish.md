# Forge Rider MS — CLOSE-OUT carte GPS (Papa 02:15)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`973d895`** (`wip(e3-forge-rider-ms-carte-gps): partial work`) — ancêtre code **`af4f9b2`**. Carry tip OK — **pas de carry frais**.

**Run précédent** `46211556549` : substance DONE (code + ISC-F4-33.1/32.1 [x] + preuves) puis `OC_STATUS=timeout` (45 min). Ce job = **close-out uniquement**.

## Travail (ordre strict — rapide)

1. Vérifier `git rev-parse HEAD` = `973d895…` (ou descendant). Confirmer ISA : `- [x] ISC-F4-33.1` et `- [x] ISC-F4-32.1`. Confirmer source : `removeListener(() {})` **absent** ; `startLiveTracking` + `_driverAnimationListener` présents.
2. **Ne pas** installer Flutter. **Ne pas** relancer les tests. **Ne pas** retoucher `lib/` ni goldens. **Ne pas** re-tick si déjà `[x]`.
3. Si un ISC encore `[ ]` seulement alors — commandes EXACTES (pas de `ISATool help`) :

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --isc ISC-F4-33.1 \
  --evidence "close-out : tip $(git rev-parse --short HEAD) ; déjà livré run 46211556549 @af4f9b2 ; 49/49 map + 297/297 unit+widget"
```

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --isc ISC-F4-32.1 \
  --evidence "close-out : tip $(git rev-parse --short HEAD) ; listener par référence @af4f9b2 ; removeListener(() {}) absent"
```

4. Append Decisions + verify (EXACT) :

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts append \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --section "Decisions" \
  --text "$(printf '%s\n' "- **$(date -u +%Y-%m-%d\ %H:%M) UTC — Forge close-out carte GPS** : tip 973d895 / code af4f9b2 vérifiés ; ISC-F4-33.1 [x] + ISC-F4-32.1 [x] ; removeListener(() {}) absent ; F4-30 HOLD ; F4-21 intact ; aucun golden touché.")"
```

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md
```

5. Commit docs si dirty (auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`). Écrire `/tmp/task_done.md` PASS close-out + tip SHA + ISC [x]. Écrire `.fullrun/e3-forge-rider-ms-carte-gps-finish_DONE.md` (PASS, tip, ISC [x], code af4f9b2). **STOP** immédiatement.

## Hors scope

Flutter · re-tests · regen goldens · F4-30 · F4-21 · SOS v1 · Artemis · merge · carry · `ISATool help` · modifier `lib/`.

## Anti-claims

Un job. Timeout précédent = plafond après substance — ici finir statut + DONE seulement.
