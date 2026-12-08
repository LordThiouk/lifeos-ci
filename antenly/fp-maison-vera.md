# Antenly fingerprint engine maison — Vera r2 (Nix 2026-12-08 14:53 Dakar)

Dépôt antenly, branche fix/isc15-replay-speech-rule-2026-11-16 @ e1fb3c5.
ISA : MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md.

Ton rôle : Vera seule, phase plan. Garde le travail déjà poussé. `phase: complete` n'est pas une preuve.

## Périmètre
- ISC-20 reste ouvert (non coché) — ne coche pas, ne ferme pas, ne lance pas close/Max.
- Ne touche pas #41 ni #50.
- Pas de code applicatif. Pas de merge.

## OBLIGATOIRE — /tmp/task_done.md (sinon le run est un FAIL réel)

Le run précédent a oublié ce fichier. Tu DOIS l'écrire **une seule fois**, comme **dernier acte** avant de t'arrêter.
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
- Ensuite résumé (SHA, ISC-20 toujours ouvert).
- Interdit : second `>` ; interdit de terminer sans ce fichier.
- Une seule commande :
  `printf '%s\n' '{"status":"pass"}' '' 'Job fp-maison-vera-r2…' > /tmp/task_done.md`
- Puis arrête-toi. Ne touche plus à `/tmp/task_done.md`.
