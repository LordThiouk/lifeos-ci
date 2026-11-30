# Verify ISATool — lecture seule (Galass, 30/11)

But : contrôler que la signature (empreinte) de chaque ISA Galass de ce dépôt est valide, telle que posée par ISATool.

## Étapes
1. Trouve `ISATool.ts` (outils LifeOS du job, ex. `find / -name ISATool.ts -path '*TOOLS*' 2>/dev/null | head -1`).
2. Pour chaque fichier existant parmi :
   - `MEMORY/WORK/20261006-galass-regression-multistop/ISA.md`
   - `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`
   - `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`
   - `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`
   - `MEMORY/WORK/20261006-galass-driver-multistop/ISA.md`
   - `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`
   lance `npx -y bun <ISATool.ts> verify <chemin>` (bun n'est pas installé sur le runner : utilise `npx -y bun`, sinon `npm i -g bun` dans un dossier temporaire ; ne touche à aucun fichier du dépôt). Si la sortie dit « stamp key absent », note-le tel quel et affiche la sortie exacte et le code retour.
3. Affiche aussi `git rev-parse HEAD`, et pour chaque ISA le nombre de lignes `- [x]` et `- [ ]`.
4. Termine par une ligne `VERIFY-RESULT: <chemin>=OK|KO` par ISA.

## Interdits
Lecture seule : aucune modification de fichier, aucun commit, aucun push, aucun tick, aucun `adopt`. N'affiche aucune clé ni secret. STOP après l'étape 4.
