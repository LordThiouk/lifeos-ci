# Antenly fr-01 — étape Vera (plan), relance r3 (Nix 2026-12-08 14:53 Dakar)

Dépôt antenly, branche isa/fr-01-vera-2026-11-26 @ 02829a1.
ISA : MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md.
Source de vérité : page d'audit (docs/audit-coverage-2026-11-10.md) > docs/PRD.md > ISA.

Ton rôle : Vera seule, phase plan. Via ISATool.ts uniquement. Garde le travail déjà poussé (options des 4 décisions Papa). Ne tranche aucune décision Papa. Ne lance pas Serena.

AUCUN code applicatif. Pas de passage à l'étape suivante. Commits petits si besoin, auteur Papa Diop <76528706+LordThiouk@users.noreply.github.com>. Pas de git push. Ne touche pas .fullrun.

## OBLIGATOIRE — /tmp/task_done.md (sinon le run est un FAIL réel)

La relance précédente a oublié ce fichier. Tu DOIS l'écrire **une seule fois**, comme **dernier acte** avant de t'arrêter.
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}` (rien d'autre sur cette ligne).
- Ensuite le résumé factuel (SHA, constats).
- Interdit : réécrire avec un second `>` ; interdit de terminer sans ce fichier.
- Une seule commande, un seul `>` :
  `printf '%s\n' '{"status":"pass"}' '' 'Job fr01-vera-r3…' > /tmp/task_done.md`
- Puis arrête-toi immédiatement. Ne touche plus à `/tmp/task_done.md`.
