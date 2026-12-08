# Antenly fingerprint engine maison — étape Vera (plan) (Nix 2026-12-08 14:33 Dakar)

Dépôt antenly, branche fix/isc15-replay-speech-rule-2026-11-16 @ de7a706.
ISA : MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md.

Ton rôle : Vera seule, phase plan. Relis l'ISA via ISATool.ts. `phase: complete` n'est pas une preuve et ne ferme rien.

## Périmètre

- ISC-20 reste ouvert (non coché) : comparatif mesuré moteur acr-senegal (référence clean-room) vs moteur maison — ne coche pas, ne ferme pas, ne lance pas close/Max.
- Ne touche pas aux PR #41 ni #50, ni à leurs branches.
- Pas de close. Pas de code applicatif. Pas de merge. Pas de push (le harnais pousse).
- Si des décisions Papa manquent d'options : liste les options dans Decisions, marque « décision Papa », ne tranche pas.
- Si l'ordre de build ou les probes ISC-20 sont flous : précise les options / la commande de preuve attendue sans inventer de seuil.

AUCUN code. Commits petits si tu modifies l'ISA, auteur Papa Diop <76528706+LordThiouk@users.noreply.github.com>. Ne touche pas .fullrun. Aucune clé, chemin audio réel ou secret dans les docs.

## Fin de job — task_done (obligatoire, une seule écriture)

Quand le travail est fini, écris `/tmp/task_done.md` **une seule fois**.
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}` (rien d'autre sur cette ligne).
- Ensuite le résumé factuel (SHA, constats, ISC-20 toujours ouvert).
- Interdit : réécrire ce fichier avec `>` une deuxième fois ; interdit d'écraser la première ligne.
- Exemple correct (une commande, un seul `>`) :
  `printf '%s\n' '{"status":"pass"}' '' 'résumé…' > /tmp/task_done.md`
- Puis arrête-toi. Ne touche plus à `/tmp/task_done.md`.
