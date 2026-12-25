# Vera — re-signature du plan de fr-01 après l'audit (Papa, 2026-12-25)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
L'audit 51706196576 a trouvé du code testé seul mais absent du worker réel. Six critères et A4 sont décochés (14/23) ; aucun intitulé d'ISC n'a changé.

## Ta mission : Vera seule (audit de structure)
1. Lance `ISATool.ts verify`, `CheckCompleteness.ts` et `ISAGate.ts --json` (dans `../lifeos/LIFEOS/TOOLS/`) sur l'ISA. Sorties brutes.
2. Relis ISC-1 à ISC-23 et A1 à A6 : vérifiable, seuil clair, outil nommé, ancré. Contrôle ISC-13 à ISC-17, ISC-20, ISC-23 et les décisions et
   constats du 2026-12-25. ISC-5, ISC-6 et ISC-8 sont hors périmètre par décision de Papa ; leur destination existe
   (`MEMORY/WORK/2026-12-25-fr-01-exploitation-pilote/ISA.md`).
3. `fail` seulement si un critère est invérifiable ; le reste en remarques.

## Interdits
Aucune édition, aucune coche, aucun code, aucun build ni revue. N'écris pas `fullrun-carry.json` : le workflow signe si ton verdict est `pass`.
Aucun secret, IP, e-mail ni URL de flux dans les sorties.

## /tmp/task_done.md
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis les sorties, le tableau critère par critère et les remarques.
