# Antenly fingerprint-engine — Build sur le vrai audio (2026-12-22)

Dépôt antenly, branche `isa/fp-engine-2026-12-21` (PR #101). ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`. Aucun écran : tout est `code`.
IGNORE la branche orpheline `build/ISA/F0-51080885164`. Repars du code existant, ne réécris pas l'historique.

## Le vrai audio est monté
Les 170 fichiers `.opus` annotés de `review-750` sont téléchargés AVANT toi dans le dossier de la variable d'environnement `CORPUS_DIR` (chemins relatifs identiques au champ `file` du manifeste `data/annotation/review-750/manifest-review-750.json`). Aucun jeton dans ton environnement : ne télécharge rien, n'affiche aucun secret.
- Bascule du banc synthétique vers le vrai corpus radio : `export ANTENLY_CORPUS_AUDIO="$CORPUS_DIR"` (ou le paramètre équivalent du banc existant). Si `CORPUS_DIR` est vide ou absent, dis-le dans les preuves et ne fabrique aucune mesure.

## État de départ (déjà acquis, ne pas refaire)
- **ISC-11 et ISC-16 sont DÉJÀ cochés** (mesurés sur `radio-review-750-real`) : ne les relance pas, ne les décoche pas.
- ISC-4 : l'optimisation FFT (gather-load, tables de twiddle par étage) a ramené 60 s d'audio à 0,022 s, soit 950,8 s sur 30 j sur 4 vCPU (cible < 60 s). Latence P95 8,4 ms : ne la dégrade pas.
- Le banc réel est `radio-review-750-real` (`work-dir out/fingerprint-eval-real`, 100 références) : réutilise-le.

## Ordre de travail (strict)
1. **Priorité 1 — mesurer et boucler ISC-2, ISC-8 et ISC-12** sur le vrai corpus (`CORPUS_DIR`, banc `radio-review-750-real`), avec les sondes de `api/src/antenly_api/eval/fingerprint.py`. Une mesure par ISC, dans cet ordre ; coche via ISATool UNIQUEMENT celles dont le seuil est réellement prouvé ; une mesure qui échoue est consignée (chiffres exacts) sans coche, puis on passe à la suivante.
2. **Priorité 2 — ISC-4** : parallélise l'ingestion Rust multi-cœurs (`rayon` sur les fichiers / blocs, zéro contention de verrous : pas de `Mutex` partagé sur le chemin chaud, fusion des résultats par thread) et optimise encore le chemin chaud CQT/FFT, pour descendre l'extrapolation 30 jours sous 60 s sur 8 cœurs. Le runner CI n'a que 4 cœurs : la mesure finale à 8 cœurs sera faite hors CI. Livre donc le code parallélisé + un benchmark mono-cœur et 4 cœurs prouvé (chiffres exacts, extrapolation 30 j), sans cocher ISC-4 tant que la preuve ≥ 8 cœurs manque.
3. **ISC-23 : NE PAS TOUCHER.** Le moteur de référence `acr-senegal` est externe.

## INTERDIT : boucler sur `eval.fingerprint`
Chaque mesure qui passe doit être cochée IMMÉDIATEMENT, avant la suivante :
`bun LIFEOS/TOOLS/ISATool.ts tick --isc ISC-N --evidence "<chiffres exacts>"`, puis `git commit`. Lance chaque évaluation UNE fois par ISC. Une édition de code ou un tick doit exister avant tout nouveau lancement lourd. Les évaluations lourdes tournent en arrière-plan avec sortie dans `/tmp/*.log` ; une commande bash ne dépasse jamais 120 s en avant-plan. Budget : 60 min, prévois le commit final avant la coupure.

## Preuves de fin (obligatoires)
`cargo test` et `pytest engine/tests` verts ; `git status --porcelain` propre : aucun cache, `out/`, audio ou fichier temporaire suivi par git (tout intermédiaire sous `/tmp/`). Ne commite que du code, des tests et `ISA.md` (via ISATool).

## Règles
- Toute modification d'`ISA.md` passe par `bun LIFEOS/TOOLS/ISATool.ts` (jamais à la main).
- Clean-room : aucun code concurrent, aucun appel réseau sortant dans le moteur.
- Ne commite jamais d'audio ni de copie du corpus.
- Pas de merge, pas de push sur main, pas de force-push. Ne touche pas `.fullrun`.
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
