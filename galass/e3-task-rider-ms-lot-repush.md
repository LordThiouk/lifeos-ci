# Task — Reprise merge Rider MS+lot (push annulé, Papa 08:55)

Dépôt **`Galass_Rider`**. Branche **`integration/rider-ms-lot-20261129`**.

## Diagnostic run `46240818500`
- Merge local **`e51ae986`** (`merge: intégration MS (303f027) + lot (cc65dbc)`), tests 417 PASS + goldens 10 PASS.
- Push workflow : **`rebase sur origin/… impossible (conflit), push annulé`** → tip distant encore **`cc65dbc`**.
- Fin job : `OC_STATUS=quota` (failure). Travail non poussé.

## Interdits
- Pas de `git push` / `git remote` / toucher credentials.
- Pas `feat/lot-w2-rider`, `feat/multistop-rider-close-2026-11-20`, `main`.
- Pas `--update-goldens`, pas coche ISC.

## Procédure

1. Branche :
```bash
git checkout integration/rider-ms-lot-20261129
git branch --show-current   # DOIT = integration/rider-ms-lot-20261129
```
Si `git fetch` échoue (Username/auth) : **ne pas** casser le remote ; continuer avec les objets déjà présents (`git cat-file -t <sha>`).

2. Partir du tip distant si possible :
```bash
git rev-parse origin/integration/rider-ms-lot-20261129 2>/dev/null || true
git reset --hard origin/integration/rider-ms-lot-20261129   # si la ref existe
# sinon rester sur tip local propre puis merge
```

3. Merge MS :
```bash
git merge --no-ff 303f02755b6e27e64dec609aa232e02e229fed38 \
  -m "merge: intégration MS (303f027) + lot (integration tip)"
```
Règles conflits : frise/map/F4-27/30 **MS gagne** ; lot client **lot gagne** ; 4 PNG = blobs exacts `303f027` :
`course_en_cours_simple.png`, `course_terminee.png`, `course_en_cours_f427_2_arrets.png`, `course_en_cours_f427_3_arrets.png`.

4. **Anti-rebase-drop / anti-conflit push** (avant task_done) :
```bash
# Si origin a bougé et est accessible :
git merge-base --is-ancestor origin/integration/rider-ms-lot-20261129 HEAD \
  || git merge --no-ff origin/integration/rider-ms-lot-20261129 \
       -m "merge: absorbe tip distant avant push workflow"
git log -3 --format='%h %p %s'
git rev-parse HEAD
```

5. Preuves Flutter **3.44.8** :
```bash
flutter analyze
flutter test
flutter test test/goldens/rider
```
0 failed. `/tmp/task_done.md` avec SHA + log -3. **Pas de push.**
