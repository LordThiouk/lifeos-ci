# Build ciblé — ISA fingerprint-engine : robustesse pitch/vitesse, FPR 100k, perf index, CQT

Dépôt : LordThiouk/antenly. Branche de travail : `isa/fp-engine-2026-12-21` (PR brouillon #101 vers main).
ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md` (23 ISC, anti-critères A1 à A4 ; 14/23 cochées au départ).
La branche contient désormais le code construit par le build-parallel (moteur landmark Rust, index, matching, tests Python, évaluateur), ramené par fast-forward.

## Règles strictes

- Interdiction absolue de `git push`, `git merge`, `git rebase`, `git commit` : le workflow `task.yml` fait lui-même le commit et le push. Travaille seulement dans l'arbre de travail.
- Ne touche jamais `main`, ni aucune autre branche.
- L'ISA `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md` ne se modifie QUE via l'outil LifeOS `bun LIFEOS/TOOLS/ISATool.ts` (clone LifeOS fourni par le workflow, en lecture seule côté outil ; cherche son mode d'emploi avec `--help`). JAMAIS d'édition à la main de `ISA.md`. Si l'outil ne peut pas écrire l'ISA, n'y touche pas et dis-le.
- Aucun code, paramètre, table ou binaire concurrent (ACRCloud, acr-senegal) dans antenly (anti-critère A1).
- Aucun test sauté, affaibli ou seuil abaissé pour faire passer un critère. Aucune mesure inventée : une ISC n'est cochée que si sa commande de l'ISA produit réellement une valeur au seuil.
- N'affiche aucun secret, jeton, IP, e-mail ni URL de flux.

## Lecture préalable

1. `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md` : chaque ISC, son seuil, sa commande (section Verification), ses anti-critères.
2. `MEMORY/WORK/2026-11-02-fingerprint-engine/PLAN-SERENA-2026-12-21.md` et `fullrun-carry.json`.
3. Le code existant : `engine/crates/antenly-core/src/` (`fingerprint.rs`, `index.rs`, `matching.rs`, `fft.rs`, `audio.rs`, `config.rs`), `engine/crates/antenly-cli/src/main.rs`, `engine/tests/*.py`, `api/src/antenly_api/eval/fingerprint.py`.
4. Mesure d'abord l'état de départ : lance les commandes de chaque ISC ouverte et note les valeurs brutes.

## Travail demandé (ISC de code ouvertes)

1. **ISC-8** (pitch ±5 % : rappel ≥ 85 %, dernière mesure 0 %) et **ISC-11** (vitesse ±1 % : rappel ≥ 95 %, dernière mesure ~0,15 %) : implémente un appariement landmark tolérant au pitch/tempo (et/ou le moteur CQT de ISC-12) pour que les deux passent, sans dégrader ISC-1 (rappel 97 % sur signal propre) ni ISC-2 (FPR).
2. **ISC-2** (FPR < 0,1 % sur 100 000 extraits hors catalogue) : corrige le crash `OSError: Directory not empty` du test 100k, puis atteins le seuil.
3. **ISC-4** (ingestion de 30 jours d'une chaîne < 60 s, p95 < 200 ms ; dernière estimation ~1135 s) : optimise le chemin d'indexation/ingestion Rust, réactive le test s'il est sauté, et fais passer `engine/tests/test_index_perf.py`.
4. **ISC-16** (tolérance par axe : rappel ≥ 97 % sous décalage temporel ; dérive fréquentielle absorbée à ≥ 97 % ou refusée explicitement sur 100 % des cas ; 0 match partiel silencieux ; 0 mauvais titre) : corrige et fais passer.
5. **ISC-12** (second moteur CQT, union des candidats strictement meilleure que le meilleur moteur seul), **ISC-18** (balayage paires par pic, courbe votes/bruit, coût d'index) et **ISC-19** (courbe densité/stabilité + arbitrage écrit avec coût d'index) : implémente et fais passer.
6. **ISC-9** (bruit blanc 0 dB : dernière mesure 0,0 % de rappel) : améliore la robustesse au bruit et publie la valeur mesurée.

Priorité si le temps manque : ISC-8, ISC-11, ISC-2, ISC-4, ISC-16, puis ISC-12, ISC-18, ISC-19, ISC-9. Laisse **ISC-23** (comparatif externe acr-senegal, exige un corpus réel) non cochée, sauf si elle est réellement vérifiable.

## Vérification

- Lance `cargo test` dans `engine/`, `uv run pytest engine/tests/` (ou `pytest` disponible) et chaque commande `uv run python -m antenly_api.eval.fingerprint ...` citée par l'ISA pour ISC-1, 2, 8, 9, 11, 12, 16, 18, 19.
- Enregistre les sorties brutes exactes (pass/fail/skip et valeurs mesurées).
- Mets à jour l'ISA uniquement via `ISATool.ts` : coche seulement les ISC dont la mesure brute atteint le seuil, ajoute les entrées de journal/décision via l'outil.

## Sortie attendue

Termine stdout par un résumé en français :
- VERDICT en une phrase ;
- tableau ISC-1..ISC-23 : état avant → après, valeur mesurée brute, commande, cochée ou non ;
- comptes bruts `cargo test` et `pytest` ;
- liste de ce qui reste ouvert et pourquoi.
Écris ensuite `/tmp/task_done.md` avec une première ligne `{"status":"pass"}` si toutes les ISC de code visées passent, sinon `{"status":"fail"}`.
