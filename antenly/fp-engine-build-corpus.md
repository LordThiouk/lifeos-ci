# Antenly fingerprint-engine — Build sur le vrai audio (2026-12-22)

Dépôt antenly, branche `isa/fp-engine-2026-12-21` (PR #101). ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`. Aucun écran : tout est `code`.
IGNORE la branche orpheline `build/ISA/F0-51080885164`. Repars du code existant, ne réécris pas l'historique.

## Le vrai audio est monté
Les 170 fichiers `.opus` annotés de `review-750` sont téléchargés AVANT toi dans le dossier de la variable d'environnement `CORPUS_DIR` (chemins relatifs identiques au champ `file` du manifeste `data/annotation/review-750/manifest-review-750.json`). Aucun jeton dans ton environnement : ne télécharge rien, n'affiche aucun secret.
- Bascule du banc synthétique vers le vrai corpus radio : `export ANTENLY_CORPUS_AUDIO="$CORPUS_DIR"` (ou le paramètre équivalent du banc existant). Si `CORPUS_DIR` est vide ou absent, dis-le dans les preuves et ne fabrique aucune mesure.

## État de départ (r4, tête `c716de5`)
17/23 ISC cochés. Ouverts : ISC-2, 4, 8, 12, 18, 23. Le run r3 a été coupé au plafond : son travail partiel reste sur `build/ISA/F0-51227801438` et n'est PAS repris (il casse le rappel landmark et double l'index). Ne le fusionne pas, ne le copie pas, ne supprime pas la branche.
Causes établies par audit, à ne pas re-diagnostiquer :
- les faux positifs d'ISC-2 viennent surtout du bras CQT (`match_cqt` compare un spectre moyen, une seule clé commune suffit) ;
- `_pitch_shift` du banc déplace les amplitudes en gardant les phases : ce n'est pas un vrai changement de hauteur ;
- `save()` n'écrit pas les postings construits à l'ingestion, `load()` les reconstruit : travail jeté ;
- le stockage CQT pèse environ 46 Mo/h sur 51.

## Décisions de Papa (2026-12-23)
- ISC-8 : corriger la transformation de pitch du banc et publier l'ANCIEN et le NOUVEAU score. Le seuil de 85 % ne bouge pas.
- CQT : retiré de la décision d'admission et du stockage d'index. ISC-12 reste OUVERT. Garde le module `cqt.rs` (hors admission), ne le supprime pas.

## Ordre de travail (strict, un commit par étape)
1. **Mesurer ISC-2 avec `--engine=landmark`** sur le vrai corpus (100 000 extraits), AVANT toute édition du moteur. Liste les FP par fichier hold-out, référence reconnue et position : plusieurs extraits consécutifs d'un même fichier sur la même référence, à décalage constant, signalent une probable rediffusion (vrai match). Consigne la liste agrégée ; ne retire AUCUN FP du compte sans décision de Papa.
2. **`cqt.rs`, `match_union`** : le CQT n'admet plus rien ; `match_union` appelle `match_query_robust` (hypothèses pitch et vitesse). Le résultat doit être identique au bras landmark.
3. **`api/src/antenly_api/eval/fingerprint.py`** : vrai pitch shift par rééchantillonnage puis `atempo` ffmpeg (durée conservée, hauteur x ratio), appliqué à la référence entière puis découpé au même décalage. Garde l'ancienne transformation sous une condition nommée `legacy`. Ajoute un test : une salve de 1000 Hz à t=1,5 s reste à t=1,5 s et passe à 1050 Hz. Mesure ISC-8 dans les deux versions.
4. **`index.rs` et `main.rs`** : ne plus calculer ni stocker les fenêtres CQT à l'ingestion, ne plus construire les postings jetés. Publie taille (Mo/h) et temps mono / 4 cœurs, avant et après.
5. **`matching.rs` et `config.rs`** : seuil affiné, suivi d'une vérification par nombre d'ancres distinctes, répartition dans le temps et marge sur la 2e référence candidate. Attention : exiger 50 trames d'ancrage distinctes sur 1,8 s fait tomber le rappel à presque zéro ; calibre. Calibre sur des fichiers DISJOINTS du catalogue et du hold-out d'ISC-2, puis mesure une seule fois.
6. **`fft.rs`, `fingerprint.rs`, `index.rs`** : à commencer seulement si les étapes 1 à 5 sont commitées et s'il reste au moins 20 min. FFT f32 maison déterministe (aucun choix AVX/SSE à l'exécution, ISC-3 vérifié octet par octet), puissance sans racine, traitement par blocs, maximum glissant van Herk, format d'index v2 (hash 24 bits, ancres en delta, postings triés). Nouvelle version de config si les empreintes changent. Sinon, laisse l'étape 6 au run suivant et dis-le.

Garde-fous de rappel à chaque étape : ISC-1 >= 97 %, ISC-10 >= 97 %, ISC-11 >= 95 %. Si une étape les casse, annule-la et consigne pourquoi.
ISC-23 : NE PAS TOUCHER. ISC-4 : aucune coche sans mesure sur 8 cœurs ou plus. Zéro code GPL/AGPL.

## Signature
Après la dernière édition de code, rejoue les vérifications des 17 ISC déjà cochés et ré-ancre-les via `ISATool tick --evidence`. Ne ré-ancre que ce que tu as réellement rejoué ; si le temps manque, liste les ISC non rejoués au lieu de fabriquer une preuve.

## Gestion du temps (le run r3 est mort au plafond)
Une commande sans sortie pendant 360 s te fait couper. Tout calcul long tourne en `nohup ... > /tmp/x.log 2>&1 &` et écrit une ligne de progression au moins toutes les 60 s ; consulte le log par commandes de moins de 90 s. Pas de prototypage Python prolongé : édite le Rust et mesure. À 45 min, arrête les nouveautés, commite et consigne.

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
