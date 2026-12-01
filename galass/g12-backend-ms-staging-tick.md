# ISATool only — Backend MS, cocher les sondes staging (preuve fournie par Papa, exécutée sur son accès)

Dépôt Galass_backend, branche integration/ms-lot-20261129. ISA : MEMORY/WORK/20261006-galass-regression-multistop/ISA.md. 6 opérations ISATool max.

Contexte : le runner CI n'a aucun accès staging (documenté job g10, commit 4c5429dcd). Papa a exécuté lui-même les 4 sondes sur son accès staging réel le 01/12/2026 entre 06:17 et 06:24 Dakar, sur /var/www/galass-staging, et relayé les sorties brutes. Ce job ne réexécute rien : il transcrit fidèlement la preuve fournie et coche avec cette preuve citée (classe "staging probe (Papa GO)", conforme à la colonne Test Strategy de chaque ISC).

Preuves à citer telles quelles (ne rien inventer au-delà) :

1. **ISC-22.1 / ISC-22** : `rollback.sh /var/www/galass-staging staging` — AVANT HEAD=b09a09d31, last-good=b09a09d31, previous-good=774656a29 ; comportement W6 nominal (last-good==current-sha → cible previous-good) ; APRÈS HEAD=774656a29 = previous-good-sha lu avant le run ; ROLLBACK_RC=0 ; ligne deploy-history.log 2026-12-01T06:23:26Z confirmant le rollback et le "last-good demoted" (ISC-22.3). Restauration faite ensuite vers b09a09d31.
2. **ISC-39.1** : POST /api/driver/rides/complete-stop/320 (ride test 320, stop 230) à 06:22:12.834Z, réponse 200 à 06:22:13.370Z ; log `STOP_COMPLETED broadcast {"ride_id":320,"stop_id":230,"channel":"rider-user-900001",...}` à 06:22:12/13, écart ≤1s.
3. **ISC-39.2** : même requête, log `STOP_COMPLETED broadcast {...,"channel":"rider-driver-900001",...}` à 06:22:13, écart ≤1s. Lignes `pusher_broadcast` confirmant les 2 canaux.
4. **ISC-56.1** : `Log::error('ISC-56.1-PROBE-MARKER-1796105870')` exécuté, ligne trouvée dans core/storage/logs/laravel.log (ligne 2137) en <2s : `[2026-12-01 06:17:50] production.ERROR: ISC-56.1-PROBE-MARKER-1796105870`. Note honnête à conserver dans la preuve : LOG_CHANNEL staging = `single` (laravel.log), pas `daily`, donc le critère "fichier du jour" est satisfait par ce fichier unique.

À faire :
1. `git rev-parse HEAD`, `ISATool verify` (provenance).
2. `ISATool tick ISC-22.1` avec la preuve du rollback.
3. `ISATool tick ISC-39.1` avec la preuve du canal rider-user.
4. `ISATool tick ISC-39.2` avec la preuve du canal rider-driver.
5. `ISATool tick ISC-56.1` avec la preuve du marqueur (+ note LOG_CHANNEL=single).
6. Si ISC-22 (parent) et le conteneur ISC-56 peuvent se fermer par rollup maintenant que leurs enfants sont prouvés (vérifie dans l'ISA s'ils sont de simples rollups sans preuve propre), coche-les aussi ; sinon laisse-les tels quels et dis pourquoi.

`ISATool verify` après chaque écriture, contrôle IDs avant/après. Ne touche à AUCUNE autre case (surtout pas ISC-21/24.x qui restent hors scope, ni ISC-23 FAILED). Pas de push vers main, aucun déploiement ici.

Sortie /tmp/task_done.md : 1re ligne JSON {"status":"pass"} ou {"status":"fail"}. Puis 6 lignes max listant ce qui a été coché.
