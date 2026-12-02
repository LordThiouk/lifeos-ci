# Vera : complétude structurelle + re-signature des étapes 1-3 — ISA multistop (porte completeness_pre)

Dépôt et branche = ceux du job (`integration/*`). ISA = `IN_ISA` (section `## ISA`). Ne lis ni ne modifie aucun autre dossier ISA que celui de `IN_ISA` (le dossier voisin « lot » appartient à une autre ISA et à un autre carry).

## Contexte
`FullRunPreflight --start-step verify|build` rend code 2 : la porte redescend à `completeness_pre`. Il faut (a) savoir pourquoi `CheckCompleteness` échoue, (b) corriger UNIQUEMENT ce qui est de la pure structure et prouvable, (c) re-signer les étapes 1-3 du carry. Le build (étape 4) sera re-signé dans un autre job : ne le fais pas ici.

## Interdit
- Aucun changement de code ni de fichier hors `MEMORY/WORK/<dossier de IN_ISA>/`. Aucune édition manuelle de `ISA.md` : uniquement `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts <verbe> …` (une commande par appel, sans `;` `&` `|`).
- Ne coche, ne décoche, ne renomme et ne supprime AUCUNE claim ISC ; ne change ni leurs intitulés, ni `progress`, ni `phase`. Ne pose aucun marqueur `[scope:…]`. Ne touche pas aux critères ouverts (`- [ ]`) : ils sont des décisions de Papa.
- Pas de merge, pas de force-push, pas de `git reset/revert`. Aucun secret/IP affiché. Timeout/quota → STOP proprement.

## Étapes (commandes < 90 s)
1. `git rev-parse HEAD`, `git status --porcelain` (vide).
2. `bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify <ISA>` ; en cas de mismatch de signature, UN seul `adopt`, puis re-`verify`.
3. `bun ~/.claude/LIFEOS/TOOLS/CheckCompleteness.ts <ISA> --json` : note le JSON complet (status, gaps[]).
4. Pour chaque gap : si c'est de la pure structure (section requise vide/absente, anti-claim non reconnue, titre `## ` dupliqué, section mal placée) ET corrigeable par ISATool sans toucher à une claim, corrige-le. Si cela exige de modifier le fond d'une claim ou d'inventer une preuve, NE LE FAIS PAS : liste-le dans le rapport.
5. Relance `CheckCompleteness --json` puis `FullRunPreflight.ts --isa <ISA> --start-step build --chain-phase build --details`. Documente le `got`, le code et les raisons.
6. Si `CheckCompleteness` est `pass` : audit Vera (sections présentes, pas d'ISC orphelin, au moins une anti-claim, Test Strategy cohérente) puis exporte le carry signé étapes 1-3 via le préambule CI et commit UNIQUEMENT `ISA.md` et `fullrun-carry.json` du dossier : `chore(isa): complétude + carry étapes 1-3 re-signé — <slug>`. Si `fail` : ne signe pas ; si tu as corrigé de la structure, commit ces seules corrections ISA : `chore(isa): corrige la structure (CheckCompleteness) — <slug>`.
7. Rapport `/tmp/task_done.md` : première ligne `{"status":"pass"}` si CheckCompleteness est `pass` et le préflight `--start-step build` rend `got build`, sinon `{"status":"fail"}`. Puis : SHA, JSON CheckCompleteness avant/après (tronqué à 150 lignes), corrections faites (ligne par ligne), gaps restants avec la raison. PROUVÉ vs INTERPRÉTÉ. Dernière ligne `VERDICT: PASS` ou `VERDICT: FAIL`.
