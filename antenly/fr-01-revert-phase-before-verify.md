# Retour de phase ISA fr-01 AVANT verify — `phase: complete` → `phase: verify` (règle Papa 2026-12-20)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` (PR #53), tête attendue `11cb6b005bd7be519e3eeff8c9bd224bc8140f8d`. ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Rôle : correction du seul champ `phase` du frontmatter de l'ISA, en UN seul commit poussé sur `isa/fr-01-vera-2026-11-26`. Ne merge jamais la PR. Ne lance ni verify ni max.

## Pourquoi
Règle de Papa (2026-12-20) : une ISA ne passe jamais en `phase: complete` tant que `verify` et `max` ne sont pas tous les deux passés. Le commit de clôture `d7e6817a` a mis `phase: complete` avant verify/max. Au commit `f2b1f0bc` (juste avant), la phase était `marking`. `verify` est une phase valide de la liste LifeOS (`ISARender.ts` : observe, think, plan, build, execute, verify, learn, complete) et correspond à l'étape en cours : on revient donc à `phase: verify`.

## À faire (UNIQUEMENT ceci)
1. Si la tête de la branche n'est pas `11cb6b00`, ou si le frontmatter n'a pas `phase: complete` : ne rien modifier, écrire `{"status":"fail"}` avec la raison dans /tmp/task_done.md.
2. `bun LIFEOS/TOOLS/ISATool.ts set MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md --field phase --value verify`
   (passage obligé par ISATool, qui ré-estampille `isa_stamp` avec la clé du dépôt). Jamais d'édition à la main.
3. Optionnel, une seule entrée courte dans `Decisions` via `ISATool.ts append` : « Décision Papa (2026-12-20) — retour de phase : complete → verify, car une ISA ne passe en complete qu'après verify ET max passés. » Rien d'autre.

## À conserver intact (octet pour octet)
- Les 4 signatures `HUMAIN` de `ISC-1`, `ISC-2`, `ISC-3`, `ISC-20` et leurs cases `[x]` ; `ISC-5`, `ISC-6`, `ISC-8` restent `[ ]`.
- La décision cadence du 2026-12-20 (10 s par défaut / 30 s levier éco) et l'entrée Changelog de clôture dans `Decisions`.
- Le résumé vérifié du soak 24 h v3 dans `Verification`.
- `progress: 20/23`.
- Aucun fichier de code ni de test modifié.

## Vérifications finales (sorties brutes dans le rapport)
- `rg -n '^phase:' <ISA>` → `phase: verify`.
- `bun LIFEOS/TOOLS/ISATool.ts verify <ISA>` → 0 erreur (pas de `provenance-mismatch`).
- `ISAGate.ts` sur l'ISA → 0 hard ; CheckCompleteness → 0 erreur.
- `git diff 11cb6b00 -- <ISA>` : seulement la ligne `phase:`, `updated`, `isa_stamp`, et au plus l'entrée Decisions ci-dessus ; aucune ligne `HUMAIN` modifiée.
- `git diff --stat 11cb6b00` ne touche que `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.

## Règles
- Aucun secret, jeton, adresse IP ou e-mail dans le code, les logs, l'ISA ou le rapport.
- Auteur du commit : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Un seul commit, pas de merge, pas de push sur main, pas de force-push.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"}, puis : SHA du commit, ligne `phase:` avant/après, sorties brutes `ISATool verify` / `ISAGate` / CheckCompleteness, `git diff 11cb6b00 -- <ISA>`.
