# Antenly fingerprint-engine — Build sur le vrai audio (2026-12-22)

Dépôt antenly, branche `isa/fp-engine-2026-12-21` (PR #101). ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`. Aucun écran : tout est `code`.
IGNORE la branche orpheline `build/ISA/F0-51080885164`. Repars du code existant, ne réécris pas l'historique.

## Le vrai audio est monté
Les 170 fichiers `.opus` annotés de `review-750` sont téléchargés AVANT toi dans le dossier de la variable d'environnement `CORPUS_DIR` (chemins relatifs identiques au champ `file` du manifeste `data/annotation/review-750/manifest-review-750.json`). Aucun jeton dans ton environnement : ne télécharge rien, n'affiche aucun secret.
- Bascule du banc synthétique vers le vrai corpus radio : `export ANTENLY_CORPUS_AUDIO="$CORPUS_DIR"` (ou le paramètre équivalent du banc existant). Si `CORPUS_DIR` est vide ou absent, dis-le dans les preuves et ne fabrique aucune mesure.

## Ordre de travail (strict)
1. **Priorité 1 — ISC-4** : optimise l'ingestion Rust. Mesure actuelle : 60 s d'audio en 0,039 s, soit 1 698 s pour 30 j ; cible < 60 s. La latence P95 (10 ms) est déjà bonne : ne la dégrade pas. Preuve : `engine/tests/test_index_perf.py` et `cargo test`. Si la preuve exige ≥ 8 cœurs et que le runner en a moins, dis-le avec les chiffres mesurés, sans cocher.
2. **Priorité 2 — ISC-2, ISC-8, ISC-11, ISC-12, ISC-16** sur le vrai audio, avec les sondes de `api/src/antenly_api/eval/fingerprint.py`.
3. **ISC-23 : NE PAS TOUCHER.** Le moteur de référence `acr-senegal` est externe et s'exécute à part ; n'écris aucun code concurrent.

## INTERDIT : boucler sur `eval.fingerprint`
Chaque mesure qui passe doit être cochée IMMÉDIATEMENT, avant la suivante :
`bun LIFEOS/TOOLS/ISATool.ts tick --isc ISC-N --evidence "<chiffres exacts>"`, puis `git commit` (pas de push avant la fin). Lance chaque évaluation UNE fois par ISC ; une mesure qui échoue est consignée (chiffres exacts) puis on passe à la suivante, sans la relancer en boucle. Une édition de code ou un tick doit exister avant tout nouveau lancement lourd.

## Règles
- Toute modification d'`ISA.md` passe par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main).
- Clean-room : aucun code concurrent, aucun appel réseau sortant dans le moteur.
- Ne commite jamais d'audio ni de copie du corpus.
- Pas de merge, pas de push sur main, pas de force-push. Ne touche pas `.fullrun`.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
