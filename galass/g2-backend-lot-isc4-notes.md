# G2 (backend lot) — fermer ISC-4 + 4 notes réglées (ISATool/bun)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (après G1). ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.
Décision Papa 01/12 00:35.

## Scope strict
Fermer **uniquement** : `ISC-4` ; et les 4 notes `- [ ]` sans ID dont le texte commence par : « Scaffolder les ISAs enfants Rider et Driver », « Ajouter l'ISC enfant `ISC-N.1` dans l'ISA phone-auth », « Miroir Linear de l'ISA », « **Caméra Driver ISC-21…21.4 + Rider ISC-85** ». Pas `ISC-50`, pas `Bridge-*`, pas `phase`.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor 68325c51d HEAD`. `verify` (mismatch → **un** `adopt`). Avant : md5 des IDs, `[x]`/`[ ]`, `progress`.
2. **ISC-4** : `rg -n "OUVERT|À REVÉRIFIER|A REVERIFIER|CORRIGÉ|OBSOLÈTE" docs/BUGS.md` ; lister les bugs traités. Cocher (`tick --isc ISC-4 --evidence "<rg → sortie>…"`) **seulement si** chaque bug clos du lot est marqué CORRIGÉ/OBSOLÈTE avec preuve (SHA ou test). Sinon : NE PAS cocher, lister les lignes fautives dans le rapport (pas de modification de `docs/BUGS.md`).
3. Notes : vérifier chaque raison par outil avant de fermer —
   - ISAs enfants Rider/Driver : `ls MEMORY/WORK/2026-11-22-galass-*-lot-client` (ou `git ls-tree`) ; ISA Rider et Driver lot présentes avec `parent: 2026-11-22-galass-lot-client` ;
   - phone-auth : `rg -n "ISC-5\.1|ISC-N\.1|phone-auth" ` dans l'ISA Rider lot (extra_repos ou chemin) ; fermer seulement si l'ISC enfant existe ; sinon ne pas fermer ;
   - miroir Linear : décision Papa/instruction : optionnel, hors lot → fermer avec cette raison (Linear mirror optionnel, CLAUDE.md : après OAuth) ;
   - caméra : `rg -n "ISC-21(\.[0-4])?:|ISC-85:" ` dans l'ISA et vérifier que ISC-21..21.4 et ISC-85 sont `[x]` ; sinon ne pas fermer.
   Fermeture d'une note = `replace --old "- [ ] <début exact>" --new "- [x] <début exact>"` puis `append --section "Decisions" --text "2026-12-01 — Papa : note <nom> fermée : <raison prouvée>"`. Ne rien supprimer.
4. Contrôle : IDs identiques ; `progress` recalculé ; `verify` OK ; comptes `[x]`/`[ ]` cohérents avec ce qui est fermé. Sinon STOP, ne pas pousser.
5. Commit `chore(isa): fermer ISC-4 + notes réglées — backend lot`. **git push**. **STOP**.

## Interdits
Pas de `main`, merge, force-push, reset, revert, suppression de branche. Aucun secret/IP/token affiché. Aucun code modifié. Timeout/quota → STOP sans retenter.

## Rapport (`/tmp/task_done.md`)
1re ligne `{"status":"pass"}` (tout fermé) ou `{"status":"fail"}` (au moins un non fermé). Puis détail par élément : fermé/non fermé + preuve. PROUVÉ vs INTERPRÉTÉ.
