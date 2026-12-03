# Vera + re-signature carry étapes 1-3 — Rider lot (gel du texte actuel d'ISC-75)

Dépôt Galass_Rider, branche integration/rider-ms-lot-20261129 (partagée avec l'ISA Rider MS : ne JAMAIS lire ni modifier `MEMORY/WORK/20261006-galass-rider-multistop/` ni son carry). ISA cible : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`.

## Contexte
Le préflight `--start-step build` échoue avec code 2 : « porte vera (proof) ; claims hors périmètre gelé : 1 ». Cause établie en lecture seule : le texte du critère ISC-75 a été réécrit par le commit 5e594451 (« ISC-75 preuve sur integration/rider-ms-lot-20261129 (pas main) », décision Papa), après le gel de Vera (carry signé à ad5ab72d). Décision de Papa : option A = re-signer Vera pour geler le texte ACTUEL d'ISC-75. Le texte d'ISC-75 ne doit donc pas être modifié.

## Interdit
Aucune modification de `lib/`, `test/`, ni d'aucune autre ISC. Aucune case cochée, décochée ou retirée ; aucun changement de phase/progress à la main ; aucun texte de critère modifié (ISC-75 comprise). ISC-50 [scope:human] intouchée. Pas de merge, force-push, reset, revert ; pas de branche supprimée. Aucun secret affiché. Timeout/quota : arrêt propre. Commande bash ≤ 90 s.

## Étapes
1. `git rev-parse HEAD` ; `bun <ISATool.ts> verify <ISA>` (mismatch de signature : un seul `adopt`, puis re-`verify`).
2. `bun <CheckCompleteness.ts> <ISA> --json` : rapporter le résultat. Tout manque de pure structure se corrige uniquement via ISATool ; aucun changement de fond.
3. Audit Vera (structure) : sections présentes, pas d'ISC orphelin, au moins un Anti, Test Strategy correcte pour chaque claim du périmètre actuel (24 claims cochées, dont ISC-75 avec son texte actuel).
4. Si l'audit est PASS : exporter le carry signé (étapes 1-3) via le préambule CI au HEAD courant (`fullrun-carry.json`), commit `wip(carry): Vera re-signé steps 1-3 (HEAD <sha>) — rider lot`. Ne pas signer l'étape 4 (build) ici.
5. Vérification finale obligatoire : relancer `FullRunPreflight.ts --isa <ISA> --start-step build --chain-phase build --details` ; consigner le code de sortie et la ligne `claims hors périmètre gelé : N`. Attendu : N = 0. Si ce n'est pas le cas, documenter précisément le code et les claims listées, sans les modifier.
6. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` ou `{"status":"fail"}`, puis constats courts, avec PROUVÉ (commandes exécutées, sorties lues) vs INTERPRÉTÉ, dernière ligne `VERDICT: PASS` ou `VERDICT: FAIL`.
