# ISATool only (le workflow task.yml gère l'ISA) — Backend MS, sondes staging (SANS déploiement)

Dépôt Galass_backend, branche integration/ms-lot-20261129. ISA : MEMORY/WORK/20261006-galass-regression-multistop/ISA.md (phase complete, 149/157). 6 opérations ISATool max.

Papa GO (01/12) : lancer les sondes staging ci-dessous, SANS merge sur main, SANS déploiement prod ni staging (le déploiement se fera à part, plus tard). On sonde l'environnement staging déjà déployé tel quel.

Périmètre STRICT (ne touche à rien d'autre, surtout pas ISC-21/ISC-24.1/ISC-24.2 qui exigent un merge main + deploy prod — interdit absolu, laisse-les ouvertes) :

1. **ISC-22.1** : exécuter `rollback.sh <site> staging` (cible par défaut) sur l'environnement staging existant ; lire `.deploy/staging/last-good-sha` AVANT le run, comparer à `git rev-parse HEAD` APRÈS. Égal → preuve. Sinon → échec, ne coche pas.
2. **ISC-39.1 / ISC-39.2** : forcer un `complete-stop` (200) sur une course de test staging, vérifier dans les logs Laravel/Pusher qu'un `STOP_COMPLETED` est émis sur `rider-user-{id}` (39.1) et `rider-driver-{id}` (39.2) en ≤1s. Si `PUSHER_BROADCAST_LOG` est à false sur staging (comme noté dans l'ISA au 2026-10-22), chercher la preuve via le debug console Pusher ou un flag équivalent déjà disponible ; si aucune preuve directe possible sans activer un flag non autorisé, documente et laisse ouvert.
3. **ISC-56.1** : forcer un marqueur `Log::error` sur staging, vérifier qu'il apparaît dans `storage/logs/laravel-*.log` du jour en ≤5s.

Avant de commencer : vérifie que tu as bien un accès SSH/API à l'environnement staging (clé, token, ou script déjà configuré dans ce repo/CI). Si l'accès manque (secret absent, pas de connexion), NE FABRIQUE RIEN : documente précisément ce qui manque dans Decisions et laisse les ISC ouvertes, status "fail" avec raison claire.

Pour chaque ISC réellement prouvée : `ISATool tick` avec preuve (commande + sortie citée). `ISATool verify` après chaque écriture, contrôle IDs avant/après. AUCUN déploiement, aucun merge main, aucun force-push, aucun secret affiché en clair.

Sortie /tmp/task_done.md : 1re ligne JSON {"status":"pass"} (au moins une sonde prouvée et cochée, rien de faux) ou {"status":"fail"} (accès manquant ou rien de prouvable). Puis 6 lignes max : quel accès trouvé/manquant, quelles ISC cochées, PROUVÉ vs INTERPRÉTÉ.
