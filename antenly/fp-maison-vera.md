# Antenly fingerprint engine maison — Vera r3 (Nix 2026-12-08 19:56 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `e1fb3c5`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Vera seule**, phase plan. Job `fp-maison-vera-r3`. Écriture ISA **uniquement via ISATool.ts**.
Garde le travail déjà poussé (Plan ISC-20). `phase: complete` n'est pas une preuve.

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur une branche ISA.
- Pas de close. Pas de Serena. Pas de code applicatif.
- **Ne coche pas ISC-20. Ne builder pas ISC-20.**
- Ne touche pas #41 ni #50.

## Décisions Papa à inscrire (ISC-20 — validées)
Inscris-les dans l'ISA (Plan ISC-20 / Décisions), sans builder ni cocher ISC-20 :

1. **Jeu gelé : (a)** — 67 fichiers + 190 décisions (ISC-13/14/15).
2. **Catalogue : (a)** si les 610 Deezer sont déjà le catalogue du banc ; sinon **(c)** catalogue gelé dédié. **Jamais (b)**.
3. **Barème : (b)** — bonne classe ISC-13/14/15.
4. **Variantes acr : (b)** — pics et simhash séparés.
5. **Clean-room : (b)** — conteneur séparé.
6. **Découpage : (a)** — ISC-20 groupé.
7. **Choix final :** inchangé — Papa après les 12 valeurs (build publie, ne tranche pas).

## OBLIGATOIRE — /tmp/task_done.md (sinon FAIL réel)

Les runs r1/r2 ont oublié ou omis ce fichier. Tu DOIS l'écrire **une seule fois**, comme **dernier acte** :
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
- Puis résumé : SHA, choix ISC-20 inscrits, ISC-20 toujours `[ ]`, pas de build, pas de close.
- Interdit : second `>` ; interdit de terminer sans ce fichier.
- Exemple : `printf '%s\n' '{"status":"pass"}' '' 'Job fp-maison-vera-r3…' > /tmp/task_done.md`
- Puis arrête-toi. Ne touche plus à `/tmp/task_done.md`.

## Consigne de fin — signature étape 2 (Nix 2026-12-08 22:28 Dakar)

Après le travail ISA, si `bun ~/.claude/LIFEOS/TOOLS/ISAGate.ts <ISA> --json` donne `blocks: false`, lance l'advance de FullRunPipeline.ts pour l'étape 2, résultat pass, et committe `fullrun-carry.json` :
`bun ~/.claude/LIFEOS/TOOLS/FullRunPipeline.ts advance --isa <ISA> --step 2 --result pass`
Puis committe le `fullrun-carry.json` produit (même dépôt / même branche), auteur Papa Diop <76528706+LordThiouk@users.noreply.github.com>. Pas de git push.
Ensuite seulement, écris `/tmp/task_done.md` une seule fois, première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`.
Recopie cette première ligne dans le compte rendu du run (corps de `task_done.md` après la ligne de statut), pour qu'elle soit lisible.

