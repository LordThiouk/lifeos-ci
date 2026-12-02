# Q2 (Backend) — Lot client F4 : capture e2e admin réelle pour ISC-41

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`, feature **F4** (ISC-41 ; ISC-42/ISC-43 déjà PASS, ne pas y toucher).

## Contexte (verify Forge + Silas du 2026-12-02, verdict fail sur ce point précis uniquement)

Le code est correct et testé : `core/app/Http/Controllers/Admin/ServiceController.php:30-31,63-68` (persistance), `:78-85` (bascule visibilité), routes `core/routes/admin.php:39-45`, vue `core/resources/views/admin/services/index.blade.php`, test `ServiceOrderVisibilityTest` vert. La preuve exigée par l'ISA (ligne ~147) est **« capture admin (Interceptor) liste des services »** montrant un réordonnancement et un masquage persistés après rechargement — **cette capture n'existe pas** dans le dépôt (aucune image trouvée).

## À faire

1. Produis une **vraie image** (pas un texte, pas un faux fichier) de l'écran admin des services (`core/resources/views/admin/services/index.blade.php`) montrant : liste des services, un réordonnancement effectué, un service basculé en masqué — après rechargement de la page (donc persisté). Utilise ce qui existe déjà dans le dépôt pour ça (Dusk si configuré, un test Laravel+headless browser, ou toute route de capture déjà outillée) ; n'installe rien de lourd si rien n'existe déjà et explique dans le rapport ce que tu as utilisé.
2. Range l'image sous un chemin de preuve canonique du lot (ex. `MEMORY/WORK/2026-11-22-galass-lot-client/_ephemeral/` ou équivalent déjà en usage ailleurs dans ce lot — vérifie `git log` pour le chemin déjà utilisé par d'autres captures de ce lot).
3. Mets à jour la Verification de l'ISC-41 avec le chemin exact de l'image et le SHA courant, via `ISATool.ts` (jamais d'édition à la main).
4. `ISATool.ts verify` avant et après.
5. `git diff` : uniquement l'image ajoutée + la ligne de Verification ISC-41. Rien d'autre ne bouge.
6. Commit clair, **push sur la branche**. **Ne touche pas à main/master. Pas de merge.**

Si, après recherche sérieuse, aucun moyen de produire une vraie capture n'existe dans ce dépôt sans gros outillage nouveau, ne fabrique rien : décris précisément dans le rapport ce qu'il faudrait pour en produire une, et laisse ISC-41 décochée.

## Anti
Pas de secret affiché. Pas de merge, pas de force-push, pas de reset. Quota/timeout → `/tmp/task_done.md` avec `{"status":"fail"}` et ce qui a été tenté.

## Après
`/tmp/task_done.md` : SHA HEAD, chemin de l'image produite (ou raison de l'échec), `progress:` avant/après.
