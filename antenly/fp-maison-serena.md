# Antenly fingerprint maison — Serena (Nix 2026-12-09 00:20 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `6d73703`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Serena seule**. Vera a déjà inscrit les décisions Papa ISC-20. Écriture ISA **uniquement via ISATool.ts**.

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur la branche ISA.
- Pas de close. Pas de code applicatif.
- **Ne rouvre pas** les choix ISC-20 déjà inscrits. **Ne builder pas ISC-20. Ne coche pas ISC-20.**

## Décisions Papa ISC-20 (déjà inscrites — à conserver)
Garde-les telles quelles, sans les rouvrir ni les modifier :

1. **Jeu gelé : (a)** — 67 fichiers + 190 décisions (ISC-13/14/15).
2. **Catalogue : (a)** si les 610 Deezer sont déjà le catalogue du banc ; sinon **(c)** catalogue gelé dédié. **Jamais (b)**.
3. **Barème : (b)** — bonne classe ISC-13/14/15.
4. **Variantes acr : (b)** — pics et simhash séparés.
5. **Clean-room : (b)** — conteneur séparé.
6. **Découpage : (a)** — ISC-20 groupé.
7. **Choix final :** inchangé — Papa après les 12 valeurs (build publie, ne tranche pas).

## À faire
1. Via ISATool.ts : plan de build en petites tâches par vague (fichier:ligne réel, test de preuve, dépendances, responsable : interface = Aditi Sharma ; logique/tests = Forge ou Engineer), à partir de l'ISA maison et du plan ISC-20 déjà écrit. ISC-20 reste `[ ]` et hors build de ce run.
2. Petits commits, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Le harness pousse. Ne touche pas `.fullrun`. Aucune URL, IP ou clé dans les docs.

## Consigne de fin — signature étape 3 (Nix 2026-12-09 00:20 Dakar)

Après le travail Serena, si `bun ~/.claude/LIFEOS/TOOLS/ISAGate.ts <ISA> --json` donne `blocks: false`, lance l'advance de FullRunPipeline.ts pour l'étape 3, résultat pass, et committe `fullrun-carry.json` :
`bun ~/.claude/LIFEOS/TOOLS/FullRunPipeline.ts advance --isa <ISA> --step 3 --result pass`
Puis committe le `fullrun-carry.json` produit (même dépôt / même branche), auteur Papa Diop <76528706+LordThiouk@users.noreply.github.com>. Pas de git push.
Ensuite seulement, écris `/tmp/task_done.md` une seule fois, première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`.
Recopie cette première ligne dans le compte rendu du run (corps de `task_done.md` après la ligne de statut), pour qu'elle soit lisible.

## OBLIGATOIRE — /tmp/task_done.md (dernier acte, une seule écriture)
Avant de t'arrêter, écris `/tmp/task_done.md` **une seule fois** :
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
- Puis résumé : SHA, plan, ISC-20 toujours `[ ]`, Serena sans code.
- Interdit : second `>` ; interdit de finir sans ce fichier.
- Exemple : `printf '%s\n' '{"status":"pass"}' '' 'Job fp-maison-serena…' > /tmp/task_done.md`
