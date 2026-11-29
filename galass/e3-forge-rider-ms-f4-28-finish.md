# Forge Rider MS — CLOSE-OUT ISC-F4-28 (Papa 01:04)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`d8bc976`** (`docs(isa): coche ISC-F4-28 (SOS) + planche main|branche|diff`).
Ancêtre wip produit : `8506ad63`. Carry OK — **pas de carry frais**.

**Run précédent** `46206118786` : substance DONE puis `OC_STATUS=timeout`. Ce job = **close-out uniquement**.

## Travail (ordre strict — rapide)

1. Vérifier `git rev-parse HEAD` = `d8bc976…` (ou descendant docs F4-28). Confirmer dans ISA.md : `- [x] ISC-F4-28`. Confirmer `.fullrun/f4-28-sos_boards/{main_7984da7,branche,diff}.png` présents.
2. **Ne pas** installer Flutter. **Ne pas** relancer les tests. **Ne pas** retoucher `lib/` ni goldens. **Ne pas** re-tick si déjà `[x]`.
3. Si tip ≠ `d8bc976` et ISC encore `[ ]` seulement alors — commandes EXACTES (pas de `ISATool help`) :

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts tick \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --isc ISC-F4-28 \
  --evidence "close-out : tip $(git rev-parse --short HEAD) ; ISC-F4-28 déjà livré run 46206118786 ; planche .fullrun/f4-28-sos_boards"
```

```bash
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts append \
  MEMORY/WORK/20261006-galass-rider-multistop/ISA.md \
  --section "Decisions" \
  --text "$(printf '%s\n' "- **$(date -u +%Y-%m-%d\ %H:%M) UTC — Forge close-out F4-28** : tip d8bc976 vérifié ; ISC-F4-28 [x] ; planche présente ; aucun code.")"
```

4. Écrire `/tmp/task_done.md` avec verdict PASS close-out + tip SHA. Écrire `.fullrun/e3-forge-rider-ms-f4-28-finish_DONE.md` (PASS, tip, ISC [x], planche OK). **STOP** immédiatement.

## Hors scope

SOS v1 · F4-21/30/32/33 · regen goldens · main · Artemis · merge · carry · `ISATool help` · Flutter download.

## Anti-claims

Un job. Zéro code. Timeout précédent = plafond après push — ici finir le statut seulement.
