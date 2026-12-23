# Antenly fp-engine — ISC-4 : accélérer l'ingestion (Papa, 2026-12-23)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `ef92f6d` (moteur r5) ou un descendant. ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`. Un seul sujet : ISC-4. Aucun écran, tout est `code`.

## Point de départ (mesuré)
- Objectif ISC-4 : 30 jours en moins de 60 s sur 8 cœurs, requête p95 sous 200 ms. Le p95 est tenu.
- Moteur r4, banc réel de 2 500 s d'audio, 4 cœurs : 272 et 462 s extrapolées selon la machine ; un cœur : 442 et 708 s. Quatre cœurs n'apportent que ×1,6 : une bonne part du chemin reste en série.
- Coûts par trame sur un cœur, avant r4 (µs) : STFT f64 1,99 ; pics et paires 1,15 ; postings 0,38 ; écriture 0,21 ; lecture WAV 0,14. Le CQT n'est plus calculé.
- Pistes mesurées à part : `realfft` f32 (MIT) ×2,4 sur la STFT ; puissance au lieu du module (sans racine) ; traitement par blocs au lieu d'une grande matrice ; maximum glissant van Herk pour les pics.
- `groups.rs` (regroupement des références identiques) coûte +7 % à 150 références, +15 % à 300, +34 % à 589 : croissance quadratique, en série.
- L'extrapolation à 30 jours part d'un petit catalogue : elle ne voit ni la mémoire, ni le coût quadratique. À dire dans tout rapport.

## Qui fait quoi (la même consigne sert à toute la chaîne)
Lis UNIQUEMENT la section de ton rôle, puis « Règles communes ». N'exécute jamais le travail d'un autre rôle.

### Architect (Serena) — étape plan
Aucun code, aucun fichier hors `ISA.md`. Ajoute au plan, via ISATool, une tâche par levier : fichier et fonction réels, gain attendu, risque, test de preuve, ordre, responsable (Engineer ou Forge). Tranche sur pièces :
1. FFT : `rustfft`/`realfft` (MIT/Apache-2.0) ou FFT maison f32. Le choix d'instructions à l'exécution (AVX, SSE) peut casser ISC-3 (empreinte identique octet pour octet entre deux machines) : impose un chemin déterministe et le test qui le prouve.
2. Parallélisme : ce qui reste en série dans `main.rs`, `index.rs` et `groups.rs`, et comment le paralléliser avec un résultat binaire identique à un seul cœur (`rayon`, MIT/Apache-2.0, ou `std::thread::scope`).
3. Regroupement : le rendre quasi linéaire sans changer ses résultats.
4. Si les empreintes changent, nouvelle version de configuration (ISC-17) et refus net des anciens index.
Dis aussi si l'objectif semble atteignable, avec le calcul. Question à noter pour Papa sans la trancher : le regroupement doit-il s'appliquer aux 30 jours d'écoute ou seulement au catalogue client ? Termine le plan par « PLAN: COMPLET ».

### Engineer / Forge — étape build
Suis le plan, un levier par commit, mesure avant et après chacun sur la même machine : médiane de 9 essais, un cœur puis tous les cœurs, avec 100 puis environ 600 références. Annule un levier qui ne gagne rien.
À préserver, avec preuve à chaque commit :
- `cargo test --release` et `pytest engine/tests` verts ; index identique octet pour octet entre un et plusieurs cœurs ;
- sur les 1 000 premiers extraits de chaque condition du banc réel (`CORPUS_DIR` monté, `ANTENLY_CORPUS_AUDIO`) : aucune baisse de rappel propre, décalage, vitesse et pitch de plus de 0,2 point ;
- groupes de références inchangés ; la règle ISC-2 des deux chiffres et `data/annotation/isc2-rebroadcasts/` intactes ; pas de règle des deux extraits d'affilée ; CQT toujours hors admission et hors index.
Ne change ni seuil d'admission ni critère. La mesure complète sera refaite à part après ce run. Rends un tableau par levier : temps avant, temps après, taille d'index, rappel.

### Verify et Max — relecture
Lecture seule sur le code. Cherche d'abord : perte de déterminisme, course entre threads, débordement sur grand catalogue, mémoire à 30 jours, licence des nouvelles dépendances (ISC-7), test qui passerait même si le code était faux. Rejoue les tests toi-même. Ne déclare pas ISC-4 atteint sans mesure sur 8 cœurs ou plus.

## Règles communes
- **Journaux publics.** Ils sont lisibles par tous : n'affiche que des chiffres agrégés. Jamais de nom de fichier audio, d'identifiant de segment, de texte transcrit, de jeton, d'IP ni d'e-mail. Redirige les sorties bavardes vers `/tmp/*.log` et n'en montre que les lignes de progression.
- **Aucun ISC coché, décoché ou ré-ancré.** Consigne les chiffres sans `tick`. Si l'étape de signature refuse à cause de preuves périmées, c'est attendu : dis-le et arrête-toi, ne contourne pas.
- `ISA.md` se modifie uniquement avec `bun LIFEOS/TOOLS/ISATool.ts`. Ne touche ni `.fullrun` ni `models.txt`.
- Pas de merge, pas de push (le harnais pousse), rien sur `main`, pas de force-push, aucune branche supprimée. Aucun workflow lancé sur le dépôt produit.
- Briques open source éprouvées d'abord, licence MIT, Apache-2.0 ou BSD vérifiée et citée. Zéro GPL/AGPL, zéro code concurrent.
- Une commande muette 360 s te fait couper : calcul long en `nohup ... > /tmp/x.log 2>&1 &`, une ligne de progression au moins par minute, lecture du log par commandes de moins de 90 s. Garde 10 minutes pour committer et conclure.
- Commits petits, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. `git status --porcelain` propre à la fin : aucun audio, texte transcrit, poids, cache ni binaire suivi.
- Sépare toujours « prouvé » (commande + chiffre) et « non prouvé ». Un résultat négatif est un résultat ; rien d'inventé.
- Dernier acte : `/tmp/task_done.md`, écrit une seule fois, première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis SHA et résumé chiffré.
