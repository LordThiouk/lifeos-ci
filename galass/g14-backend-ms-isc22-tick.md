# ISATool-only — cocher ISC-22 (rollback.sh, script complet) avec la sonde staging de Papa

Dépôt Galass_backend, branche integration/ms-lot-20261129. ISA : MEMORY/WORK/20261006-galass-regression-multistop/ISA.md.

Contexte : ISC-22.1/22.2/22.3/22.4 sont déjà `[x]`. ISC-22 (le critère parent, le script `rollback.sh` lui-même : restore SHA, composer, cache clear, reload php-fpm) est resté `[ ]` car il n'avait jamais été rejoué en entier sur staging depuis la dernière sonde. Papa vient d'exécuter `rollback.sh` réellement sur `/var/www/galass-staging` le 01/12/2026 entre 06:17 et 06:24 Dakar, zéro touche prod, et a collé la sortie brute. NE RIEN RÉ-EXÉCUTER : transcris ses preuves telles quelles.

## Preuve fournie par Papa (01/12/2026, staging)

Commande : `bash <tmp>/rollback.sh /var/www/galass-staging staging`

AVANT : HEAD=current-sha=last-good-sha = `b09a09d316967b036023ba94a46927e2a6991e24` ; previous-good-sha = `774656a291525b23b36c961b65377a18ae7c5314`.

Sortie clé :
- `rollback: restoring staging to 774656a291525b23b36c961b65377a18ae7c5314 (previous-good-sha)` — comportement W6 nominal : comme last-good == current-sha, la cible par défaut bascule sur previous-good-sha.
- `HEAD is now at 774656a29`
- Composer install + caches cleared (config/route/views/application) + php-fpm reload.
- `deploy-site: staging @ 774656a291525b23b36c961b65377a18ae7c5314 OK`
- `ROLLBACK_RC=0`
- APRÈS : HEAD = last-good-sha = `774656a291525b23b36c961b65377a18ae7c5314` (demoted, ISC-22.3).
- `deploy-history.log` : `2026-12-01T06:23:26Z ROLLBACK b09a09d316967b036023ba94a46927e2a6991e24 -> 774656a291525b23b36c961b65377a18ae7c5314 (previous-good-sha) last-good demoted`
- Restauration ensuite sur staging : `deploy-site.sh` + `promote-good-sha.sh` vers `b09a09d316967b036023ba94a46927e2a6991e24`, previous-good-sha = `774656a291525b23b36c961b65377a18ae7c5314` (staging remis dans l'état initial après la sonde).

## À faire

1. `bun <ISATool.ts> verify <ISA>` (mismatch → un seul adopt, re-verify).
2. Coche ISC-22 (ISATool tick) avec cette preuve citée telle quelle (horodatage, SHA avant/après, RC=0, ligne deploy-history, restauration finale). Ne reformule pas les chiffres, cite-les.
3. Si cette tick fait passer ISC-22 et ses 4 enfants tous `[x]`, vérifie si cela a un effet sur `progress:`/`phase:` de l'ISA (recompte-les normalement via ISATool, ne force rien à la main).
4. N'ajoute, ne modifie, ne coche RIEN d'autre (ISC-21, ISC-23, ISC-39, ISC-56 etc. restent comme ils sont — hors scope de ce job).
5. Un seul commit, scoppé à cette édition ISA. Pas de code. Pas de push.

Sortie /tmp/task_done.md : 1re ligne JSON strict {"status":"pass"} ou {"status":"fail"}. Puis 3 lignes max : ce qui a été coché, progress avant/après, PROUVÉ vs INTERPRÉTÉ.
