# Antenly fingerprint-engine — Build sur le vrai audio (2026-12-22)

Dépôt antenly, branche `isa/fp-engine-2026-12-21` (PR #101). ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`. Aucun écran : tout est `code`.
IGNORE la branche orpheline `build/ISA/F0-51080885164`. Repars du code existant, ne réécris pas l'historique.

## Le vrai audio est monté
Les 170 fichiers `.opus` annotés de `review-750` sont téléchargés AVANT toi dans le dossier de la variable d'environnement `CORPUS_DIR` (chemins relatifs identiques au champ `file` du manifeste `data/annotation/review-750/manifest-review-750.json`). Aucun jeton dans ton environnement : ne télécharge rien, n'affiche aucun secret.
- Bascule du banc synthétique vers le vrai corpus radio : `export ANTENLY_CORPUS_AUDIO="$CORPUS_DIR"` (ou le paramètre équivalent du banc existant). Si `CORPUS_DIR` est vide ou absent, dis-le dans les preuves et ne fabrique aucune mesure.

## État de départ (r3, tête `c716de5`)
17/23 ISC cochés. Ouverts : ISC-2 (29,97 % FP vs < 0,1 %), ISC-4 (610 s sur 4 cœurs vs < 60 s sur 8), ISC-8 (43,7 % / 53,55 % à ±5 % pitch vs ≥ 85 %), ISC-12 (union +12,9 pts mais non coché), ISC-18 (balayage paires/pic), ISC-23.
**Garde de signature** : le run précédent a échoué à `sign_post` car les preuves de 17 ISC cochés étaient périmées (du code a changé après leur tick). Donc : après toute modification du moteur, rejoue la vérification des ISC déjà cochés (ISC-1, 3, 5, 6, 7, 9, 10, 11, 13, 14, 15, 16, 17, 19, 20, 21, 22) et re-coche via `ISATool tick --evidence` AVANT le commit final, pour que la signature passe. Ne décoche rien.
Banc réel : `radio-review-750-real` (`work-dir` sous `/tmp`, 100 références). Code moteur Rust : `engine/crates/antenly-core`.

## Ordre de travail (strict)
1. **Priorité 1 — ISC-2 (29,97 % FP → < 0,1 %)**. Diagnostique d'abord la cause racine des ~30 % de FP sur `radio-review-750-real` : sépare les FP venant du landmark de ceux venant du CQT, et examine la règle d'admission et l'alignement temporel. Corrige le matching/scoring : cohérence stricte d'offset/alignement temporel, recalibrage de la double porte (ISC-15) et de `score_threshold` sur NOTRE banc. Cible : FP < 0,1 % (borne Clopper-Pearson 95 %) tout en gardant ISC-1 ≥ 97 %, ISC-10 ≥ 97 %, ISC-11 ≥ 95 %.
2. **Priorité 2 — ISC-8 et ISC-12** : améliore le rappel à ±5 % de pitch (≥ 85 %) par un appariement CQT par décalage de demi-tons/bins propre et sélectif, sans casser ISC-2 ; valide ISC-12 (union strictement supérieure au meilleur moteur seul).
3. **Priorité 3 — ISC-18** : exécute `--sweep-pairs-per-peak --report-index-cost`, publie la courbe votes/bruit et le coût d'index ; coche ISC-18 si prouvé.
4. **Priorité 4 — ISC-4** : optimise le chemin chaud d'ingestion Rust en t'inspirant de `scripts/corpus/preannot/fprint.py` : filtre de pics van Herk en O(n), allègement du CQT à l'ingestion, parallélisme `rayon` sans contention (pas de `Mutex` partagé, fusion par thread). Livre une mesure mono-cœur et 4 cœurs avec extrapolation 30 j ; NE coche PAS ISC-4 sans mesure ≥ 8 cœurs.
5. **ISC-23 : NE PAS TOUCHER** (mesuré hors CI).

## INTERDIT : boucler sur `eval.fingerprint`
Chaque mesure qui passe doit être cochée IMMÉDIATEMENT, avant la suivante :
`bun LIFEOS/TOOLS/ISATool.ts tick --isc ISC-N --evidence "<chiffres exacts>"`, puis `git commit`. Lance chaque évaluation UNE fois par ISC. Une édition de code ou un tick doit exister avant tout nouveau lancement lourd. Les évaluations lourdes tournent en arrière-plan avec sortie dans `/tmp/*.log` ; une commande bash ne dépasse jamais 120 s en avant-plan. Budget : 60 min, prévois le commit final avant la coupure.

## Preuves de fin (obligatoires)
`cargo test --release` et `pytest engine/tests` verts ; `git status --porcelain` propre : aucun cache, `out/`, audio ou fichier temporaire suivi par git (tout intermédiaire sous `/tmp/`). Ne commite que du code, des tests et `ISA.md` (via ISATool).

## Règles
- Toute modification d'`ISA.md` passe par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main).
- Clean-room : aucun code concurrent, aucun appel réseau sortant dans le moteur.
- Ne commite jamais d'audio ni de copie du corpus.
- Pas de merge, pas de push sur main, pas de force-push. Ne touche pas `.fullrun`.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
