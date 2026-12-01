# ISATool-only — ISC-4 : fermer les bugs de docs/BUGS.md avec les preuves déjà dans les 3 ISA "lot"

Dépôt principal Galass_backend, branche integration/ms-lot-20261129. Dépôts additionnels en lecture : Galass_Driver (branche integration/driver-ms-lot-20261129) et Galass_Rider (branche integration/rider-ms-lot-20261129).

Contexte : `docs/BUGS.md` (section "État au 2026-11-22") liste des bugs OUVERT/À REVÉRIFIER/CORRIGÉ/OBSOLÈTE, triés au 22/11. Depuis, les 3 chantiers "lot" (backend `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`, Driver `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`, Rider `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`) ont coché des critères qui correspondent à des bugs encore listés OUVERT/À REVÉRIFIER dans `docs/BUGS.md`. Papa (01/12 07:51) : les bugs corrigés sont dans les ISA lots des 3 repos, tout est là — il faut les reporter dans `docs/BUGS.md`.

À faire :
1. Lis entièrement `docs/BUGS.md` (tableau par tableau, avec la colonne "Triage 2026-11-22").
2. Lis entièrement les 3 ISA lot (backend, Driver, Rider) — section Decisions + tous les critères `[x]` avec leur preuve citée.
3. Pour CHAQUE ligne de `docs/BUGS.md` encore OUVERT ou À REVÉRIFIER, cherche si un critère `[x]` d'un des 3 ISA lot la corrige explicitement avec une preuve (SHA, commit, test nommé). Exemples probables à vérifier toi-même sans les supposer acquis : CFG-1 (import `Profile/` cassé) vs ISC-60/61 Driver lot ; CFG-4 (gradle `-Xmx`) vs ISC-61 Driver lot ; les bugs OTP/masque (R-7, D-14) vs ISC-52/53 Driver lot ; Bridge-2/caméra vs ISC-20.1/21.x Driver lot ; tout bug "ordre des arrêts/services" vs Bridge-1 Rider lot. NE SUPPOSE RIEN d'autre : si la preuve d'un ISA lot ne couvre pas exactement le comportement décrit dans la ligne BUGS.md, laisse la ligne telle quelle.
4. Pour chaque correspondance réelle et prouvée : édite la ligne de `docs/BUGS.md` — statut → CORRIGÉ (ou OBSOLÈTE si le bug n'a plus lieu d'être, ex. flux retiré), et ajoute dans la colonne preuve/triage la référence exacte (repo, fichier ISA, ISC, commit/test). Ne touche à AUCUNE ligne sans preuve réelle trouvée. N'invente aucune preuve.
5. Une fois `docs/BUGS.md` à jour, utilise ISATool sur l'ISA backend lot pour re-vérifier ISC-4 : si TOUTES les lignes qu'il couvre sont maintenant cohérentes (statut à jour avec preuve), coche ISC-4 (ISATool tick, evidence = liste des IDs fermés + leur source ISA/commit). Si des bugs restent légitimement non couverts par les ISA lot (aucune preuve trouvée), laisse ISC-4 ouverte et documente précisément lesquels restent et pourquoi (ISATool append, section Decisions).
6. Un seul commit, scoppé à `docs/BUGS.md` + l'édition ISATool de l'ISA backend lot. Pas de code, pas de test. Pas de push (le workflow s'en charge).

Rappel : ISA write only via ISATool (`verify` avant/après). docs/BUGS.md est un fichier normal, éditable directement.

Sortie /tmp/task_done.md : 1re ligne JSON strict {"status":"pass"} ou {"status":"fail"}. Puis liste courte : IDs de bugs fermés (avec preuve ISA/commit citée), ISC-4 coché ou non et pourquoi, PROUVÉ vs INTERPRÉTÉ.
