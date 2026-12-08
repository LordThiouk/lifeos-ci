# Antenly fr-01 — étape Vera (plan), relance r2 (Nix 2026-12-08 14:33 Dakar)

Dépôt antenly, branche isa/fr-01-vera-2026-11-26 @ 7126984. ISA : MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md.
Source de vérité : page d'audit (docs/audit-coverage-2026-11-10.md) > docs/PRD.md > ISA. État et graphe : docs/isa-etat-2026-11-25.md (branche isa/maj-2026-11-25, lecture).

Ton rôle : Vera seule, phase plan. Via ISATool.ts uniquement : vérifie que chaque ISC est binaire, outillé (commande de preuve), conforme au PRD et à la page ; complète ce qui manque ; ordre de build en petites tâches (interface = Aditi Sharma, logique et tests = Forge ou Engineer) avec dépendances.

Décisions : les 4 points déjà listés avec options (URLs catalogue, kit FM/TNT, HLS sénégalais, coût bande) restent ouverts — garde ces options, marque « décision Papa », ne tranche aucune. Ne lance pas Serena.

AUCUN code. Pas de passage à l'étape suivante. Commits petits, auteur Papa Diop <76528706+LordThiouk@users.noreply.github.com>. Pas de git push. Ne touche pas .fullrun. Aucune URL de flux, IP ou clé dans les docs.

## Fin de job — task_done (obligatoire, une seule écriture)

Quand le travail est fini, écris `/tmp/task_done.md` **une seule fois**.
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}` (rien d'autre sur cette ligne).
- Ensuite le résumé factuel (SHA, constats).
- Interdit : réécrire ce fichier avec `>` une deuxième fois ; interdit d'écraser la première ligne.
- Exemple correct (une commande, un seul `>`) :
  `printf '%s\n' '{"status":"pass"}' '' 'résumé…' > /tmp/task_done.md`
- Puis arrête-toi. Ne touche plus à `/tmp/task_done.md`.
