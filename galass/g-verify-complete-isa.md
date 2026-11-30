# G — preuves de clôture d'une ISA « complete » (LECTURE SEULE, aucune écriture)

Dépôt cible = celui du job, branche d'intégration indiquée. ISA = le chemin `isa_path` du job (variable `IN_ISA`).
But (Papa 30/11 23:29) : rejouer les contrôles déterministes de FullRun (étape 8 « Close ISA ») sur une ISA annoncée COMPLETE, sans rien modifier.

## Interdit
**Aucun commit, aucune modification de fichier, aucun tick/replace/adopt, aucun push.** Tu n'écris que `/tmp/task_done.md`. Ni `main`, ni merge, ni force-push. Aucun secret ni adresse serveur dans le rapport. Timeout/quota → écrire ce qui est fait et STOP.

## Étapes (une commande chacune, sortie brute dans le rapport)
1. `git rev-parse HEAD` ; noter la branche.
2. Compter dans l'ISA : lignes `- [x]`, lignes `- [ ]`, `progress:`, `phase:` (frontmatter).
3. **`bun <LIFEOS>/LIFEOS/TOOLS/ISATool.ts verify <ISA>`** (empreinte/provenance ; `provenance-mismatch` ou « stamp key absent » → le rapporter tel quel, ne PAS faire `adopt`).
4. **`bun <LIFEOS>/LIFEOS/TOOLS/CheckCompleteness.ts <ISA> --json`** (exit 0 = pass, 2 = fail) ; rapporter le JSON (gaps hard/soft).
5. `bun <LIFEOS>/LIFEOS/TOOLS/ISAGate.ts` sur l'ISA si l'outil accepte un chemin (sinon : « non applicable » et la raison).
6. Chercher dans le `## Decisions` / `## Verification` de l'ISA les verdicts **Forge** et **Max** (PASS/FAIL, SHA relu) et le dernier commit de l'ISA (`git log -1 --format='%h %ad' -- <ISA>`) : dire si un verdict PASS **postérieur au dernier commit** existe (condition de FullRun pour `phase: complete`).

## Rapport (`/tmp/task_done.md`)
Tableau : SHA HEAD, [x]/[ ] , progress, phase, verify (sortie brute), CheckCompleteness (status + gaps), ISAGate, verdicts Forge/Max (présents ? postérieurs ?). **PROUVÉ** (sorties d'outils) vs **INTERPRÉTÉ** séparés. Conclure : « clôture FullRun prouvée / incomplète : manque X ».
