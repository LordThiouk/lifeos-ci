# Q1 (Backend) — Lot client F0 : rendre ISC-3 rejouable, corriger la preuve ISC-5

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`, feature **F0 · Transversal**.

## Contexte (verify Forge + Silas du 2026-12-02, verdict fail sur ces deux points précis — ne pas réinterpréter le reste de F0, déjà PASS)

**ISC-3** (suite sécurité) : le code est présent (`core/app/Http/Middleware/VerifyCsrfToken.php:12`, `core/bootstrap/app.php:40,47,94`) mais la suite PHPUnit sécurité n'est pas rejouable au SHA courant :
`php vendor/bin/phpunit tests/Feature/Security` → 37 erreurs, `InvalidArgumentException: Please provide a valid cache path`, bootstrap `core/bootstrap/cache`/`core/storage/framework/views` manquant.

**ISC-5** (ISA phone-auth Rider, append `ISC-4.1`) : l'ISA canonique (lignes ~939 et ~1198) cite un append `ISATool append ISC-4.1` dans le dépôt `Galass_Rider` au SHA `93cf83d` — **ce SHA n'est pas résolvable** dans `Galass_Rider` (`git cat-file -t 93cf83d` échoue). La preuve citée est donc fausse ou périmée.

## À faire

1. **ISC-3** : répare le bootstrap de test backend (créer les dossiers `core/bootstrap/cache`, `core/storage/framework/views`, `core/storage/framework/sessions`, `core/storage/framework/cache` si absents et nécessaires au run, ou tout correctif de config équivalent — reste dans ce qu'il faut pour que les tests tournent, rien d'autre). Lance `php artisan test --filter=Security` (ou `vendor/bin/phpunit tests/Feature/Security`) au SHA courant et colle la sortie réelle (verte) dans l'ISA comme preuve de l'ISC-3, via `ISATool.ts`.
2. **ISC-5** : retrouve la vraie trace de l'append ISC-4.1 dans `Galass_Rider` (clone/fetch complet, `git log --all --source -- '.claude/PAI/MEMORY/WORK/galass-phone-auth-876543/ISA.md'`, ou le ledger `isa-provenance.jsonl` si accessible) et corrige la citation dans l'ISA backend (bon SHA, ancré et résolvable) via `ISATool.ts replace`. Si tu ne trouves **aucune** trace réelle de cet append après recherche sérieuse, ne fabrique rien : laisse l'ISC-5 décochée et écris dans le rapport exactement ce que tu as cherché et où, pour que Papa tranche.
3. `ISATool.ts verify` avant et après toute écriture sur l'ISA. Toute modification de l'ISA passe par `ISATool.ts` (jamais d'édition à la main).
4. `git diff` : uniquement ce qui est nécessaire à ISC-3 (bootstrap de test) et à la correction de citation ISC-5 dans l'ISA. Rien d'autre ne bouge (pas touché : ISC-1, ISC-2, ISC-4, ISC-6, déjà traités).
5. Commit clair, **push sur la branche**. **Ne touche pas à main/master. Pas de merge.**

## Anti
Pas de secret affiché (jamais `ISA_STAMP_KEY` ni token imprimé). Pas de merge, pas de force-push, pas de reset. Quota/timeout → écris ce qui est fait et ce qui manque dans `/tmp/task_done.md`, `{"status":"fail"}`.

## Après
`/tmp/task_done.md` : SHA HEAD, statut ISC-3 (sortie de test réelle ou raison du blocage), statut ISC-5 (SHA retrouvé et où, ou recherche infructueuse décrite), `progress:` avant/après.
