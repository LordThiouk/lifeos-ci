# R3 (Rider) — Lot client F2 : ISC-84 doit prouver ≤ 5 s, pas ≤ 6 s

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`, feature **F2 · Push / paiement UI**.

## Contexte (verify Forge du 2026-12-02, verdict fail sur ISC-84 — ne pas réinterpréter le reste de F2, déjà PASS/réserves)

`test/presentation/screens/payment/payment_state_latency_test.dart:157-159` avance 6 pompes d'1 s (t = 6 s) avant d'affirmer `rideCompleted` (`:168-179`) : ça prouve « ≤ 6 s », pas le seuil « ≤ 5 s » exigé par l'ISC-84. Le poll repose sur `_pendingPollInterval = 5 s` (`lib/data/controller/ride_details/ride_details_controller.dart:68`, `:264-267`) : la première requête part à t = 5 s, donc l'affichage ne peut tenir ≤ 5 s que si l'aller-retour serveur est nul dans le test.

## À faire

1. **Papa a tranché le seuil : ne le change pas.** Dans `test/presentation/screens/payment/payment_state_latency_test.dart:157-159`, borne l'avance à 5 s (`await tester.pump(const Duration(seconds: 5));`) et ajoute une mesure/assertion horodatée explicite (ex. `expect(elapsed, lessThanOrEqualTo(const Duration(seconds: 5)))` avec un chrono posé avant l'événement déclencheur) pour prouver le seuil nommé, pas juste « ça passe ».
2. Lance ce test corrigé. **Si le test tourne au rouge** avec le seuil à 5 s (c'est attendu si le premier poll ne part qu'à t=5s et qu'il faut un aller-retour), corrige le **vrai code de production** pour tenir le seuil — pas le test, pas le seuil : options possibles dans `lib/data/controller/ride_details/ride_details_controller.dart` (ex. déclencher un fetch immédiat sur l'événement de paiement plutôt que d'attendre le premier tick du poll à 5 s), en gardant `_pendingPollInterval` à 5 s pour les autres cas. Choisis le correctif le plus simple qui fait passer le test au seuil réel de 5 s, sans changer le comportement du reste du polling.
3. Rejoue le test jusqu'au vert réel (pas de régénération, pas de triche sur l'assertion).
4. **Non-régression UI obligatoire** : relance les goldens (`flutter test test/goldens` ou équivalent du repo) **sans `--update-goldens`**. S'ils cassent à cause du correctif, corrige le correctif, pas les goldens.
5. **Preuve image réelle obligatoire** : capture une vraie image (screenshot du test en mode debug/golden existant, ou export d'un golden existant pertinent à l'écran de paiement) montrant l'état attendu, et dépose-la dans `MEMORY/WORK/2026-11-22-galass-rider-lot-client/_ephemeral/EV-lotbugs-20261130/ISC-84-R13.png` (ou chemin équivalent déjà utilisé pour ce lot) — pas de diapositive texte, une vraie image.
6. Régénère `EV-lotbugs-20261130/ISC-84-R13.txt` avec la sortie réelle du test corrigé (rouge→vert si le code a dû changer, sinon juste la sortie verte au seuil 5 s).
7. Si une correction touche un champ de `ISA.md` (statut ISC-84, preuve), passe par `ISATool.ts` — jamais d'édition à la main.
8. `git diff` : le test, le correctif de code (si nécessaire), le fichier EV texte et l'image de preuve. Rien d'autre ne bouge.
9. Commit clair, **push sur la branche**. **Ne touche pas à main/master. Pas de merge.**

## Anti
Pas de secret affiché. Pas de merge, pas de force-push, pas de reset. Ne régénère **aucun** golden préexistant (seuls les ajouts de nouveaux goldens, s'il en faut, sont permis — jamais de `--update-goldens` sur l'existant). Ne change pas le seuil de 5 s. Quota/timeout → écris ce qui est fait et ce qui manque dans `/tmp/task_done.md`, `{"status":"fail"}`.

## Après
`/tmp/task_done.md` : SHA HEAD, sortie réelle du test corrigé (rouge→vert si code changé), résultat des goldens (PASS, relancés sans régénération), chemin de l'image de preuve déposée.
