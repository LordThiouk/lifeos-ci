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

### Engineer / Forge — étape build
Suis le plan « séparation parole / musique », diagnostic d'abord. Mesure en validation croisée sur l'entraînement, chiffres agrégés. Ne remplace pas le modèle de production si le critère fixé n'est pas atteint. Si le diagnostic écarte un levier, ne le construis pas.

### Verify et Max — relecture
Lecture seule. Cherche d'abord : fuite entre plis ou depuis le test, réglage choisi sur les segments notés, label d'un voisin utilisé, licence des poids non vérifiée, gain non distinguable du hasard. Recalcule un score depuis le script.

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
