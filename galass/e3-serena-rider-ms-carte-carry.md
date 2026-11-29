# Serena Rider MS — CARRY seul post Forge carte GPS (Papa 02:18)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Tip attendu : **`973d895`** (`wip` post Forge `e3-forge-rider-ms-carte-gps` — code `af4f9b2` + ISC-F4-33.1/32.1 [x]).

**Carry seulement. Ne pas coder. Ne pas cocher. Ne pas créer d’ISC.**

## Pourquoi

Forge `46211556549` a **créé** ISC-F4-33.1 + ISC-F4-32.1 → `criteriaIds` / `scope_fp` changés. Carry Serena précédent (`9f7484f`, 67 critères) **périmé**. Préflight Forge close-out `46215121176` → `exit: 2`, `got: vera` (« porte vera (proof) »).

## Travail (ordre strict)

1. Vérifier tip = `973d895…` (ou descendant). Confirmer `- [x] ISC-F4-33.1` et `- [x] ISC-F4-32.1` déjà cochés — **ne pas** re-tick.
2. CheckCompleteness rejoué (0 gap hard).
3. **Carry neuf** ancré tip courant : étapes 1 `completeness_pre`, 2 `vera`, 3 `serena` en `pass` ; `exportCarry` ; `FullRunPreflight --start-step build --chain-phase build --details` → `exit: 0`, `got: build`, `source: proof`. Clé CI existante uniquement (jamais recréée).
4. Append Decisions une ligne : carry réécrit après ISC-F4-33.1/32.1 créés+cochés par Forge ; F4-30 HOLD ; F4-21 intact.
5. Commit auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. `/tmp/task_done.md` PASS carry. **STOP**.

## Interdit

Code produit · coche/création ISC · F4-30 · F4-21 · regen goldens · Artemis · merge · main · SOS v1 · `ISATool help`

## Anti-claims

Un job. Carry seul pour débloquer `start_step=build`. Close-out Forge = job suivant.
