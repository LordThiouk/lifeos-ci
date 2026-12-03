# Verify Galass_backend lot client — rejeu réel des preuves (2026-12-03)

Tu es l'agent de review imposé par le workflow (code review, Forge ou Silas). Le workflow t'a joint ci-dessous la feature à vérifier (ISC, fichiers, preuves) et les contrôles mécaniques. Lecture seule : aucun commit, aucune modification de fichier suivi, aucun push, aucun tick, aucun `ISATool` en écriture. Tu n'écris que `/tmp/task_done.md`.

## Pourquoi ce verify est plus strict que les précédents
Des preuves ré-ancrées dans les jobs de build (« 10/10 PASS, goldens 8/8 » pour ISC-23 ; ISC-80..85) citent des chiffres alors que Flutter n'était pas installé dans ces jobs et que leurs logs ne contiennent aucune sortie de `flutter test`. Ces chiffres sont NON PROUVÉS tant que tu ne les as pas reproduits ici.

## Exigences (toutes obligatoires)
1. Flutter 3.44.8 : `flutter --version` doit l'afficher. S'il est absent, installe-le HORS dépôt : `git clone --depth 1 -b 3.44.8 https://github.com/flutter/flutter /tmp/fm/flutter` (seul, ≤ 90 s), puis `export PATH=/tmp/fm/flutter/bin:$PATH` et `flutter pub get` dans le dépôt concerné (seul).
2. Pour CHAQUE ISC de la feature : rejoue réellement la commande de test citée dans sa ligne de preuve / `## Verification` (un fichier ou un filtre par appel, ≤ 90 s) et COLLE la sortie brute utile (dernières lignes : `All tests passed!`/`+N: ...` ou `Tests: N passed`). Un résumé sans sortie brute ne compte pas.
3. Si le chiffre cité dans la preuve (N/N, 8/8, 10/10…) ne se reproduit pas exactement, ou si la commande est introuvable / non rejouable, ou si le test est rouge : l'ISC est BLOCK, avec la valeur observée et la valeur citée côte à côte.
4. Non-régression UI : lance `flutter test test/goldens` (jamais `--update-goldens`, jamais de régénération) dans le dépôt Flutter concerné et colle la sortie brute. Goldens rouges = BLOCK.
5. Périmètre gelé : lance `bun ~/.claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa <ISA> --start-step build --chain-phase build --details` (lecture seule) et dis quelle ISC il signale « hors périmètre gelé » (le préflight n'imprime parfois que le compte). Si le nom n'est pas imprimé, compare le carry (`<dossier ISA>/fullrun-carry.json`, `payload.steps["2"].criteriaIds`, entrées `ID\u0000<hash8>`) aux claims de l'ISA : le hash8 est, à l'observation, les 8 premiers caractères hexadécimaux du sha256 de TOUT le texte de la ligne après `<ID>: ` (crochets `[app: ...]` et preuve inclus, sans espace final) ; pour un ID à sous-numéro (`ISC-83.1`) l'ID du carry est tronqué au premier point (`ISC-83`) et le texte hashé est celui qui suit `ISC-83.1: `. Marque cette méthode INTERPRÉTÉ. Dans ton rapport, nomme l'ISC concernée si elle fait partie de ta feature, sinon indique simplement que tu l'as cherchée.
6. Toute preuve dont le chiffre ne se reproduit pas = BLOCK de la feature.

## Interdits
Ne pas lire `evidence/`, `kuna_*.c`, `match_*.md`. Aucun secret, aucune IP/URL de serveur dans le rapport. Pas de `flutter build`/`run`, pas de gradle. Une commande bash ≤ 90 s (coupe-circuit silence 180 s). Remets l'arbre propre après les tests (`git checkout -- pubspec.lock` ; supprime les fichiers générés non suivis, jamais dans `MEMORY/`). Timeout/quota : écris ce que tu as vérifié et ce qui manque, statut fail. N'invente aucun résultat.

## Spécifique Backend
- Dépôt `Galass_backend` (Laravel/PHP), branche `integration/ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`. Dépôts enfants disponibles en lecture : `../extra/Galass_Rider` et `../extra/Galass_Driver`.
- ISC PHP (12, 30.2, 40, 42, 43, 44 et les autres ISC backend de ta feature) : rejoue la commande `php artisan test --filter=...` citée, un filtre par appel, et colle la sortie brute. Si l'environnement PHP/BDD ne permet pas de la rejouer, l'ISC est BLOCK (non reproductible) avec la sortie d'erreur exacte.
- ISC enfants (Driver 80..82.1, Rider 83..85) : AVANT de rejouer, `git -C ../extra/Galass_Rider fetch origin` puis `git -C ../extra/Galass_Rider checkout --detach origin/integration/rider-ms-lot-20261129` ; idem `../extra/Galass_Driver` avec `origin/integration/driver-ms-lot-20261129`. Dans le dépôt enfant : `flutter pub get` puis les tests cités (un fichier par appel), puis `flutter test test/goldens`. N'y modifie rien ; remets l'arbre propre. Cite le dépôt et le sha7 enfant pour chaque résultat.
- ISC retirées par Papa (ISC-30, ISC-30.1, Bridge-3) : ne les juge pas, signale seulement leur état. ISC-21 (deploy-prod) et ISC-39/39.1/39.2 (staging) ne doivent pas être cochées : signale toute coche.
- F0 (ISC-1..6) et ISC non rejouables localement (probes staging, preuves humaines) : indique-le dans INTERPRÉTÉ sans inventer de sortie ; ne bloque que si une preuve cochée cite une commande rejouable dont le résultat diffère.


## Rapport `/tmp/task_done.md`
- 1re ligne exactement `{"status":"pass"}` ou `{"status":"fail"}` (pass seulement si TOUS les ISC de la feature sont PASS avec sortie brute reproduite, goldens verts).
- Puis : SHA relu (dépôt cible et dépôts enfants le cas échéant), rôle, feature, tableau `ISC | commande rejouée | valeur citée | valeur observée | verdict (PASS/BLOCK)`, sorties brutes des tests et des goldens, section PROUVÉ (exécuté ici) vs INTERPRÉTÉ (déduit), ISC « hors périmètre gelé » (préflight), et pour un BLOCK la liste précise des corrections.
- Dernière ligne : `VERDICT: PASS` ou `VERDICT: BLOCK`, cohérente avec la première.
