# Antenly fr-01 — Serena (Nix 2026-12-08 19:56 Dakar)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` @ `ece79e9`.
ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Source de vérité : `docs/audit-coverage-2026-11-10.md` > `docs/PRD.md` > ISA.

Ton rôle : **Serena seule**. Vera r3 est un vrai PASS. Écriture ISA **uniquement via ISATool.ts**.

## Interdits
- Pas de merge, pas de push main, pas de force-push.
- Pas de `model=`. Pas de `task.yml` sur la branche ISA.
- Pas de close. Pas de code applicatif.
- Ne rouvre aucune autre option Papa. Les 7 décisions déjà reportées restent inchangées.

## Décisions Papa à inscrire (les 4 choix (a) — validés)
Inscris-les telles quelles dans l'ISA (Décisions / options), sans les rouvrir :

1. **URL du catalogue : (a)** — admission par sonde datée et provenance typée ; le pool reste la seule source.
2. **Kit FM/TNT : (a)** — laissé à fr-16.
3. **HLS sénégalais : (a)** — attendre l'inventaire daté.
4. **Bande passante : (a)** — plafond du PRD après la mesure ISC-20.

## À faire
1. Via ISATool.ts : plan de build en petites tâches par vague (fichier:ligne réel, test de preuve, dépendances, responsable : interface = Aditi Sharma ; logique/tests = Forge ou Engineer). Signale l'ISC de bascule par région manquant comme tâche à ajouter, sans trancher.
2. Inscris les 4 choix (a) ci-dessus.
3. Petits commits, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Le harness pousse. Ne touche pas `.fullrun`. Aucune URL de flux, IP ou clé dans les docs.

## Consigne de fin — signature étape 3 (Nix 2026-12-08 22:53 Dakar)

Après le travail Serena, si `bun ~/.claude/LIFEOS/TOOLS/ISAGate.ts <ISA> --json` donne `blocks: false`, lance l'advance de FullRunPipeline.ts pour l'étape 3, résultat pass, et committe `fullrun-carry.json` :
`bun ~/.claude/LIFEOS/TOOLS/FullRunPipeline.ts advance --isa <ISA> --step 3 --result pass`
Puis committe le `fullrun-carry.json` produit (même dépôt / même branche), auteur Papa Diop <76528706+LordThiouk@users.noreply.github.com>. Pas de git push.
Ensuite seulement, écris `/tmp/task_done.md` une seule fois, première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`.
Recopie cette première ligne dans le compte rendu du run (corps de `task_done.md` après la ligne de statut), pour qu'elle soit lisible.

## OBLIGATOIRE — /tmp/task_done.md (dernier acte, une seule écriture)
Avant de t'arrêter, écris `/tmp/task_done.md` **une seule fois** :
- Première ligne exactement : `{"status":"pass"}` ou `{"status":"fail"}`.
- Puis résumé : SHA, 4 choix inscrits, plan, Serena sans code.
- Interdit : second `>` ; interdit de finir sans ce fichier.
- Exemple : `printf '%s\n' '{"status":"pass"}' '' 'Job fr01-serena…' > /tmp/task_done.md`
