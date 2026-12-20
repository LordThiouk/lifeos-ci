# Recadrer puis cocher l'anti-critère A3 — antenly fr-01 (PR #53), décision de Papa du 2026-12-20

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` (PR #53), tête attendue `8ed7c337a16bcaf830c85c3352baba90a2c5eb5d`. ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Rôle : appliquer une décision de Papa sur A3 via les outils ISA uniquement, vérifier sur code et tests réels, cocher A3. Un seul commit poussé sur `isa/fr-01-vera-2026-11-26`. Ne merge jamais la PR. Ne lance ni verify, ni max, ni human-tick.

## Décision de Papa (2026-12-20 12:13, Dakar)
A3 doit être recadrée sur le seul périmètre de fr-01 (ingestion live) : aucun segment audio n'est conservé après le calcul de l'empreinte (`WorkerConfig.purge_audio=True` et nettoyage de `session_dir` dans `channel_loop.py`). L'API d'extraction de 10 s réservée à un client authentifié n'est PAS dans fr-01 : elle relève de `MEMORY/WORK/2026-11-02-audio-buffer/ISA.md` et `MEMORY/WORK/2026-11-02-fr-11-extrait-preuve/ISA.md` (ces deux ISA ne sont pas modifiées ici).

## 1. Garde-fous de départ
- Si la tête n'est pas `8ed7c337`, ou si `phase` n'est pas `verify`, ou si A3 n'est pas `[ ]` : ne rien modifier, écrire `{"status":"fail"}` avec la raison.

## 2. Recadrer A3 (outils ISA, JAMAIS d'édition manuelle de ISA.md)
- Lis l'aide de l'outil (`bun LIFEOS/TOOLS/ISATool.ts --help` et le skill ISA) pour trouver la commande officielle qui amende le texte d'un critère et celle qui consigne une décision / changelog. N'édite jamais ISA.md à la main, n'utilise ni sed ni éditeur.
- Nouveau texte de A3 (le préfixe « Anti: » est conservé) : « Anti: Dans l'ingestion live (fr-01), aucun segment audio brut n'est conservé après le calcul de l'empreinte : `WorkerConfig.purge_audio=True` et le nettoyage de `session_dir` dans `channel_loop.py` le garantissent. La réémission d'audio via l'API d'extraction de 10 s réservée à un client authentifié est hors périmètre de fr-01 (portée par les ISA audio-buffer et fr-11-extrait-preuve). »
- Consigne la décision de Papa (date, source « décision de Papa 2026-12-20 12:13 Dakar », raison : A3 d'origine mélangeait ingestion live et API d'extraction 10 s, qui n'existe pas dans fr-01) dans Decisions / Changelog via l'outil. Ne présente jamais cette décision comme signée par HUMAIN : elle est seulement consignée.

## 3. Prouver puis cocher A3
- Inspecte le code (fichier:ligne) : `WorkerConfig.purge_audio` (valeur par défaut True et son usage), nettoyage de `session_dir` dans `channel_loop.py`.
- Exécute les tests réels qui couvrent la purge (cherche-les avec rg : purge_audio, session_dir ; lance les fichiers de test ciblés puis la suite concernée, ex. `uv run --project api pytest` ou le runner du worker). Colle les sorties brutes dans /tmp/task_done.md.
- A3 n'est prouvée que si le code garantit la purge ET qu'un test (ou une inspection fichier:ligne concluante) le démontre. N'invente aucune preuve. Si ce n'est pas prouvé : laisse A3 `[ ]`, ne commite rien d'autre que ce qui est cohérent, et dis exactement ce qui manque.
- Si prouvée : `bun LIFEOS/TOOLS/ISATool.ts tick MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md --isc A3 --evidence "<commande + résultat + fichier:ligne>"` (ancre de commit incluse par l'outil).

## 4. À conserver strictement
- `phase: verify`. Jamais `phase: complete`.
- Les 4 signatures HUMAIN de ISC-1, ISC-2, ISC-3, ISC-20 et leurs cases [x], octet pour octet ; ISC-5, ISC-6, ISC-8 restent `[ ]`.
- A1, A2, A4, A5, A6 restent `[x]` tels quels. La décision cadence du 2026-12-20 et le résumé du soak 24 h v3 restent intacts.
- 0 modification de fichier de code ou de test (seulement ISA.md, et fullrun-carry.json si le workflow le réécrit : le signaler).

## 5. Vérifications finales obligatoires (sorties brutes)
- `bun LIFEOS/TOOLS/ISATool.ts verify <ISA>` → 0 erreur ; ISAGate.ts → 0 hard ; CheckCompleteness → 0 erreur.
- `rg -n '^phase:' <ISA>` → `phase: verify`.
- `git diff 8ed7c337 -- <ISA>` : seulement la ligne A3, la décision, la preuve, `updated`, `isa_stamp`, `progress` si recalculé ; aucune ligne HUMAIN modifiée.
- `git diff --stat 8ed7c337` : uniquement l'ISA (et éventuellement fullrun-carry.json).

## Règles
- Aucun secret, jeton, adresse IP ou e-mail dans le code, les logs, l'ISA ou le rapport.
- Auteur du commit : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Pas de merge, pas de push sur main, pas de force-push.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"}, puis : SHA du commit, texte final de A3, décision consignée, preuve (commande, sortie, fichier:ligne), sorties brutes des vérifications du §5.
