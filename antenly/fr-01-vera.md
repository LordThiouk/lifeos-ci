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

## Consigne de fin — signature étape 2 (Nix 2026-12-08 22:28 Dakar)

Après le travail ISA, si `bun ~/.claude/LIFEOS/TOOLS/ISAGate.ts <ISA> --json` donne `blocks: false`, lance l'advance de FullRunPipeline.ts pour l'étape 2, résultat pass, et committe `fullrun-carry.json` :
`bun ~/.claude/LIFEOS/TOOLS/FullRunPipeline.ts advance --isa <ISA> --step 2 --result pass`
Puis committe le `fullrun-carry.json` produit (même dépôt / même branche), auteur Papa Diop <76528706+LordThiouk@users.noreply.github.com>. Pas de git push.
Ensuite seulement, écris `/tmp/task_done.md` une seule fois, première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`.
Recopie cette première ligne dans le compte rendu du run (corps de `task_done.md` après la ligne de statut), pour qu'elle soit lisible.

