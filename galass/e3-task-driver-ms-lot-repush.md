# Task — Reprise merge Driver MS+lot (push perdu, Papa 08:55)

Dépôt **`Galass_Driver`**. Branche job : **`integration/driver-ms-lot-20261129`**.

## Diagnostic (ne pas refaire l’erreur)
Le run `46241284748` a bien merge en local (`1a1c74e` sur `integration/driver-ms-lot-20261129`), mais le step push du workflow a fait `git rebase origin/<branche>` **sans** `--rebase-merges` → le merge a été **aplati / vidé** quand origin a avancé vers `161e49e` (ISA). Résultat : `Push OK … (161e49e)` sans le merge MS.

## Interdits
- **Pas** de `git push` (deny agent ; le workflow pousse).
- **Pas** de toucher `feat/lot-w2-driver`, `feat/multistop-e2e-2026-11-15`, `main`.
- Pas de `--update-goldens`, pas de coche ISC, pas de merge `.fullrun`.

## Procédure stricte

1. Vérifier la branche **avant tout** :
```bash
git fetch origin integration/driver-ms-lot-20261129
git checkout integration/driver-ms-lot-20261129
git branch --show-current   # DOIT afficher exact: integration/driver-ms-lot-20261129
git reset --hard origin/integration/driver-ms-lot-20261129
git rev-parse --short HEAD  # tip distant actuel (ex. 161e49e)
```

2. Merge **sur cette branche** (pas de détaché, pas d’autre branche) :
```bash
git merge --no-ff a8264c93a5c83c96d65a0353a0e1605ba68001a9 \
  -m "merge: intégration MS Driver (a8264c9) + lot (integration tip)"
```
Conflits connus : `multistop_itinerary_progress_test.dart`, `multistop_stops_progress_test.dart`, `test/goldens/driver/README.md` — résoudre ; timeline/lib MS gagne si conflit logique MS vs lot.

3. **Anti-rebase-drop (OBLIGATOIRE avant task_done)** :
```bash
git fetch origin integration/driver-ms-lot-20261129
# Si origin a avancé pendant le run : absorber le tip distant EN GARDANT notre merge
if ! git merge-base --is-ancestor origin/integration/driver-ms-lot-20261129 HEAD; then
  git merge --no-ff origin/integration/driver-ms-lot-20261129 \
    -m "merge: absorbe tip distant avant push workflow"
fi
# Preuve : HEAD est un merge (2 parents) OU un descendant clair du merge MS
git log -3 --format='%h %p %s'
git rev-parse HEAD
test "$(git rev-list --count origin/integration/driver-ms-lot-20261129..HEAD)" -ge 1
```

4. Preuves Flutter **3.44.8** (coller sorties) :
```bash
flutter analyze
flutter test
flutter test test/goldens/driver
```
Critère : 0 failed.

5. `/tmp/task_done.md` : SHA HEAD, `git log -3`, preuve `show-current`, résultats tests. **Ne pas** `git push`.

## Critère de succès (vérifié par le dispatcher après job)
`gh api` tip `integration/driver-ms-lot-20261129` = SHA du merge (ou descendant), **pas** seulement ISA `161e49e` ; `git cat-file -p <sha>` montre 2 parents dont `a8264c9` (ou ancêtre MS).
