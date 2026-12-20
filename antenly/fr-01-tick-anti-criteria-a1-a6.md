# Cocher les anti-critères A1–A6 prouvés — antenly fr-01 (PR #53), AVANT Max global

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` (PR #53), tête attendue `bed589bb493f9bb0f02c52b74998b0a99370fb25`. ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Rôle : vérification des 6 anti-critères puis coche, via ISATool uniquement, de ceux qui sont prouvés. Un seul commit poussé sur `isa/fr-01-vera-2026-11-26`. Ne merge jamais la PR. Ne lance ni verify, ni max, ni human-tick.

## Pourquoi
La porte du Max global (`max-global-preflight-gate.sh`) refuse tant que des claims ouvertes hors `scope:human|phase-2|deferred` restent : ici les anti-critères `A1`–`A6` (`ISA.md` section `## Anti-criteria`, l. 191–196), encore `[ ]`.

## 1. Vérifier concrètement chaque anti-critère (sorties brutes dans /tmp/task_done.md)
Pour chacun, inspecte le code (fichier:ligne) ET exécute les tests réels qui le couvrent, depuis la racine du dépôt, par exemple `uv run --project api pytest api/tests -q` (ou les fichiers de test ciblés). Colle les sorties brutes.
- **A1** — Aucun flux simulé quand la source est en panne (état `unavailable` avec preuve, jamais de simulation).
- **A2** — Aucun trou d'ingestion comblé par interpolation.
- **A3** — Aucun audio brut réémis hors de l'API d'extraction de 10 s réservée à un client authentifié ; aucun fichier brut conservé au-delà de la fenêtre du tampon.
- **A4** — Aucun échec local (décodage, disque, mémoire, tampon) ne dégrade l'état de la source.
- **A5** — Aucune coupure tolérée effacée de la couverture pour lisser un chiffre.
- **A6** — Aucun débruitage spectral inséré en amont de l'extraction d'empreinte.
Un anti-critère n'est **prouvé** que si le code l'empêche réellement et qu'un test (ou une inspection fichier:ligne concluante) le démontre. N'invente aucune preuve.

## 2. Cocher uniquement ce qui est prouvé
- Si la tête n'est pas `bed589bb`, ou si `phase` n'est pas `verify` : ne rien modifier, écrire `{"status":"fail"}` avec la raison.
- Pour chaque anti-critère prouvé : `bun LIFEOS/TOOLS/ISATool.ts tick MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md --isc A<n> --evidence "<commande exécutée + résultat + fichier:ligne>"`.
- **Jamais d'édition manuelle de `ISA.md`.**
- Un anti-critère non prouvé reste `[ ]` : le signaler dans /tmp/task_done.md avec la raison précise.
- La preuve courte (fichier:ligne / commande) est celle consignée par `tick` dans `Verification`.

## 3. À conserver strictement
- `phase: verify` dans le frontmatter. **Jamais `phase: complete`** (règle de Papa : `complete` seulement après verify ET max passés). Ne change pas la phase.
- Les 4 signatures `HUMAIN` de `ISC-1`, `ISC-2`, `ISC-3`, `ISC-20` et leurs cases `[x]`, octet pour octet ; `ISC-5`, `ISC-6`, `ISC-8` restent `[ ]`.
- La décision cadence du 2026-12-20 et le résumé du soak 24 h v3.
- `progress: 20/23` (si l'outil le recalcule autrement, le signaler sans le corriger à la main).
- **0 modification de fichier de code ou de test.**

## 4. Vérifications finales obligatoires (sorties brutes)
- `bun LIFEOS/TOOLS/ISATool.ts verify MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` → 0 erreur.
- `ISAGate.ts` sur l'ISA → 0 hard ; CheckCompleteness → 0 erreur.
- `rg -n '^phase:' <ISA>` → `phase: verify`.
- `git diff bed589bb -- <ISA>` : seulement les lignes `A1`–`A6` cochées, leurs lignes de preuve dans `Verification`, `updated`, `isa_stamp` ; aucune ligne `HUMAIN` modifiée.
- `git diff --stat bed589bb` : uniquement `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` (et éventuellement `fullrun-carry.json` si le workflow le réécrit ; le signaler).
- Si aucun anti-critère n'est prouvé : aucun commit, `{"status":"fail"}` avec les raisons.

## Règles
- Aucun secret, jeton, adresse IP ou e-mail dans le code, les logs, l'ISA ou le rapport.
- Auteur du commit : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Pas de merge, pas de push sur main, pas de force-push.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"}, puis : SHA du commit, pour A1..A6 : prouvé ou non + preuve (commande, sortie, fichier:ligne), liste des anti-critères cochés et non cochés, sorties brutes `ISATool verify` / `ISAGate` / CheckCompleteness, `rg '^phase:'`, `git diff --stat bed589bb`.
