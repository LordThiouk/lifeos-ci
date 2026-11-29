# Forge emu — correctif virtualscene + swangle_indirect (Papa 04:40)

Dépôt `galass-emu-actions-pub`, branche **`cursor/e2e-lot-l5-admin-wire-e410`**.
Tip attendu : **`581574c`**. Reprendre le contenu utile de la PR #18 tip **`63a6136`** (fichier script) — **sans merger** la PR emu #19 ni #18.

ISA (si le workflow l’exige) : `MEMORY/WORK/20261123-galass-emu-golden-anti-regression/ISA.md` — **aucune** coche ISC obligatoire pour ce correctif YAML ; Decisions append OK.

Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## Scope EXACT (rien d’autre)

Fichier : `.github/workflows/artemis-staging-e2e.yml`

1. **GPU lot** : partout où le ternaire lot/lane-a utilise `angle_indirect`, remplacer par **`swangle_indirect`**.
   - Cible typique (≈ l.329 tip actuel) :
     ```yaml
     -gpu ${{ (inputs.lane == 'a' || inputs.scenario == 'lot') && 'swangle_indirect' || 'swiftshader_indirect' }}
     ```
   - Garder **`-camera-back ${{ inputs.scenario == 'lot' && 'virtualscene' || 'none' }}`** inchangé.

2. **pre-emulator-launch-script** (bloc YAML multiligne actuel ≈ l.334–345) : remplacer **tout** le bloc inline par **une seule ligne** :
   ```yaml
   pre-emulator-launch-script: bash e2e/boot-diag-pre.sh
   ```

3. **Copier** `e2e/boot-diag-pre.sh` depuis le commit **`63a6136`** (PR #18) vers la branche tip. Le script doit écrire :
   - `hw.camera.back=virtualscene`
   - `hw.gpu.mode=swangle_indirect`
   (et le reste du script PR #18 : front emulated, gpu.enabled=yes, sed des anciennes clés).

## Vérification locale

```bash
test -f e2e/boot-diag-pre.sh
grep -n 'swangle_indirect' .github/workflows/artemis-staging-e2e.yml
grep -n 'angle_indirect' .github/workflows/artemis-staging-e2e.yml || true   # doit être vide (ou hors lot)
grep -n 'pre-emulator-launch-script: bash e2e/boot-diag-pre.sh' .github/workflows/artemis-staging-e2e.yml
grep -n 'hw.camera.back=virtualscene' e2e/boot-diag-pre.sh
grep -n 'hw.gpu.mode=swangle_indirect' e2e/boot-diag-pre.sh
bash -n e2e/boot-diag-pre.sh
```

## ISATool (si Decisions)

```bash
ISATool append --isa MEMORY/WORK/20261123-galass-emu-golden-anti-regression/ISA.md --section Decisions \
  --text '**2026-11-29 — Papa 04:40 virtualscene.** artemis-staging-e2e.yml : GPU lot = swangle_indirect ; pre-emu = bash e2e/boot-diag-pre.sh (virtualscene + swangle_indirect). Pas de merge PR #19. Pas d’essai 5.'
```

**Interdit : `ISATool help`.**

## Interdit

- Merger PR emu **#19** (ou #18) sur main.
- Lancer / dispatcher **essai 5** Artemis.
- Modifier `_agent-run.yml` ou `test.yml`.
- Toucher apps Rider/Driver/backend.
- Deploy staging/prod.

## Done

Commit + push sur `cursor/e2e-lot-l5-admin-wire-e410`. `/tmp/task_done.md` avec tip SHA + grep preuves. **STOP**.
