# Antenly fr-04 — nouveau plan : séparer parole et musique (Papa, 2026-12-23)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`. ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`. Un seul sujet : la confusion entre `parole` et `musique`. Le modèle actuel (variante A, « A existant ») reste la base : on ne le remplace pas, on cherche ce qui le complète. Aucun écran, tout est `code`. L'ISA reste au build : pas de vera, ne change pas `phase`.

## Point de départ (validation croisée, 5 plis par fichier, 516 segments notés, entraînement seul)
- Modèle actuel : 74,8 % (386/516, IC 95 % 70,9 à 78,4). 130 erreurs, dont 55 paroles et 47 musiques manquées : parole et musique portent 102 erreurs sur 130.
- Rappel : parole 205/260, musique 164/211, pub 10/21, jingle 7/24. Précision : parole 205/258, musique 164/196, pub 10/18, jingle 7/17.
- Erreurs par station : zikfm 30/87, rtsmatam 29/91, rfm 27/90, sudfm 22/88, afiafm 18/85, lovefm 4/75.
- La matrice de confusion n'a pas été publiée : on ne sait pas combien de paroles partent en musique et inversement. À mesurer en premier.

## Déjà essayé, sans gain (avec les segments ajoutés, lot B compris)
Segments ajoutés 73,8 % ; niveau normalisé 73,1 ; régression équilibrée 63,4 ; embeddings EfficientAT 64,0 ; embeddings normalisés 64,7 ; leur combinaison avec le modèle actuel 70,2 ; avec la répétition 65,5, 71,1 et 62,4. Ne replanifie aucun de ces essais à l'identique. Plus de données du même type n'a pas aidé : pas de lot C.

## Règles d'annotation de Papa
Jingle : identité courte de la station ou d'une émission, même musicale ; plusieurs jingles d'affilée restent `jingle`. Musique : morceau d'artiste ; une note de kora est `musique`. ISC-10 : la superposition musique + parole porte un drapeau séparé de la classe.

## Qui fait quoi (la même consigne sert à toute la chaîne)
Lis UNIQUEMENT la section de ton rôle, puis « Règles communes ». N'exécute jamais le travail d'un autre rôle.

### Architect (Serena) — étape plan
Aucun code, aucun fichier hors `ISA.md`, `ISATool.ts` uniquement.
1. **« Out of Scope »** : l'essai ISC-6 par le texte est ABANDONNÉ (Papa, 2026-12-23). La transcription reste donc hors périmètre. Par `replace`, écris la ligne ainsi : « Transcription complète (essai ISC-6 par le texte abandonné le 2026-12-23) ». Retire l'essai du plan actif et des vagues à venir, sans effacer les anciennes décisions.
2. **ISC-6** : consigne dans Decisions le résultat du rapport `asr-isc6-2026-12-23.md`, sur les mêmes 260 segments : texte 46,5 % au mieux (121/260), son 54,2 % (141/260), type majoritaire de la station 54,6 % (142/260). ISC-6 reste ouvert, seuil inchangé, rien de coché. Ne planifie aucune transcription, wolof compris.
3. **Nouveau plan parole / musique**, en petites tâches : fichier et fonction réels, responsable, test de preuve, ordre, budget CPU (4 cœurs). Commence par un diagnostic chiffré : matrice de confusion, erreurs par station, part de voix sur fond musical, de chant et de rap, segments mélangés ou mal bornés. Chaque levier doit viser une cause que ce diagnostic peut confirmer ou écarter.
4. Leviers : deux ou trois au plus, ajoutés au modèle actuel (par exemple une seconde décision réservée aux cas où il hésite entre parole et musique). Briques éprouvées, licence du code ET des poids vérifiée et citée (MIT, Apache-2.0, BSD).
5. Fixe AVANT la mesure le critère de réussite : exactitude au-dessus de 74,8 % sur les mêmes 516 segments, avec comparaison appariée au modèle actuel, sans recul de pub ni de jingle. Fixe aussi le critère d'abandon.
6. Protocole sans fuite : mêmes 5 plis, 47 fichiers de test (`split.json`) jamais ouverts, aucun label d'un segment voisin, réglages choisis dans le pli.
Papa relit ce plan AVANT tout build : écris-le pour qu'il puisse décider, avec en tête un résumé de dix lignes au plus (causes supposées, leviers, critères de réussite et d'abandon). Termine par « PLAN: COMPLET ».

### Engineer / Anvil / Forge — étape build
Papa a relu et autorisé le plan « FR-04 séparer parole et musique » (`2aa3baa`), avec UNE correction, qui prime sur le texte du plan. Les agents passent l'un après l'autre : lis `git log` et le rapport, continue ce qui est fait, ne le refais pas.

**Correction de Papa (2026-12-23) : portes L1 et L2.** Les 102 erreurs citées dans le plan sont les paroles (55) et les musiques (47) manquées, quelle que soit la classe prédite. Certaines sont peut-être parties en `pub` ou en `jingle` : ce ne sont pas 102 confusions parole ↔ musique. Soit C = (vérité parole, prédit musique) + (vérité musique, prédit parole), lu dans la matrice 4×4 hors pli.
- L1 seulement si C représente au moins 60 % des 130 erreurs (C ≥ 78) ET si la bande d'hésitation contient au moins 25 % de C.
- L2 seulement si la zone mélangée, superposée ou mal bornée contient au moins 25 % de C ET si son taux de confusion parole ↔ musique dépasse d'au moins 10 points celui des segments purs.
- Pourcentages inchangés, dénominateur corrigé. Plus aucun seuil fixe calculé sur 102 (« ≥ 26 »). Portes non révisables après lecture du diagnostic.

**Première tâche, avant tout code et toute mesure** (premier agent seulement) : écris cette correction dans l'ISA avec `bun LIFEOS/TOOLS/ISATool.ts` uniquement : `replace` sur les passages du plan qui utilisent 102 ou 26 dans les mesures 1, 5 et 6 et dans les deux portes, puis `append` d'une décision datée « Papa, 2026-12-23 ». Ne touche à rien d'autre dans l'ISA, ni à `phase`. Commit séparé.

**Ensuite, dans l'ordre du plan :**
1. Diagnostic D0, obligatoire. Reproduis d'abord 386/516 exactement ; sinon, arrêt et écart documenté. Publie la matrice 4×4 et C dans le rapport, committé avant tout levier.
2. **Si aucune porte n'est franchie, le travail s'arrête là** : rapport négatif committé, aucun levier codé, `pass` avec la mention « arrêt après diagnostic ». Les agents suivants ne relancent rien et ne changent pas les portes.
3. Sinon, construis seulement le ou les leviers dont la porte est franchie, puis mesure.

**Réussite**, les trois à la fois : au moins 387/516 ; gain apparié contre le modèle actuel distinguable du hasard (règle du plan) ; aucun recul de pub ni de jingle, en rappel (10/21 et 7/24) comme en précision (10/18 et 7/17). 387/516 seul ne suffit pas. Sinon le modèle de production reste inchangé et le résultat négatif est publié tel quel.

Ne recoche pas les ISC 1, 5, 7, 8, 9 et 10 et ne les rejoue pas ici : leurs preuves seront refaites plus tard, sur accord de Papa. N'ouvre aucun des 47 fichiers de test.
**Ne perds pas ton travail :** une sauvegarde automatique pousse ta branche. Jamais de `git reset` vers un ancien commit, `commit --amend`, `rebase` ni `stash` ; ajoute tes commits par-dessus les `wip(autosave)`.

### Verify et Max — relecture
Lecture seule. Cherche d'abord : portes calculées sur autre chose que les vraies confusions, fuite entre plis ou depuis le test, réglage choisi sur les segments notés, label d'un voisin utilisé, licence des poids non vérifiée, gain non distinguable du hasard. Recalcule un score depuis le script.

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
