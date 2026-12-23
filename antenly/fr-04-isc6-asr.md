# Antenly fr-04 — ISC-6 : essai par le texte de la parole (Papa, 2026-12-23)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `8d6158a` ou un descendant. ISA : `MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`. Un seul sujet : ISC-6, type d'émission des segments `parole`. Décision de Papa (2026-12-23) : la transcription sort de « Out of Scope » et ISC-6 revient dans le plan actif. C'est un ESSAI, pas une mise en production : ne modifie pas `api/src`. L'ISA reste au build : ne repars pas de vera, ne change pas `phase`. Aucun écran, tout est `code`.

## Point de départ (mesuré, validation croisée sur l'entraînement)
- Type majoritaire de la station : 49,6 % (129/260). Modèle actuel : 46,2 %. Embeddings audio : 45,4 %. Avec le contexte du fichier : 53,1 %, meilleur résultat par le son.
- Mise à jour avec le lot B à l'entraînement (mêmes 260 segments, mêmes plis) : type majoritaire de la station 54,6 % (142/260) ; meilleur résultat par le son 54,2 % (141/260), prière 8 sur 31. Un essai qui s'entraîne avec `train-extra` se compare à ces deux chiffres-ci, pas aux précédents.
- Répartition des 260 segments notés : débat 119, journal 81, prière 31, magazine 18, musique 10, publicité 1. Prière : 0 sur 31 reconnue, et seulement 4 fichiers en contiennent.
- Langue jamais annotée : le corpus mêle sans doute français, wolof et arabe. À vérifier, pas à supposer.
- Seuil ISC-6 : 85 %. Rien ne dit que le texte y suffira.

## Briques candidates (licences relevées sur leur fiche, à revérifier)
- `faster-whisper` et `Systran/faster-whisper-small` (MIT) : multilingue, CPU en int8. Le wolof ne fait PAS partie de ses langues.
- `M9and2M/whisper-small-wolof` (MIT), `cifope/whisper-small-wolof` et `speechbrain/asr-wav2vec2-dvoice-wolof` (Apache-2.0) : wolof. Leurs taux d'erreur publiés ne portent pas sur de la radio.
- `intfloat/multilingual-e5-small` (MIT) : représentation de phrase multilingue.
- Écarte les modèles à accès restreint ou sans licence claire.

## Qui fait quoi (la même consigne sert à toute la chaîne)
Lis UNIQUEMENT la section de ton rôle, puis « Règles communes ». N'exécute jamais le travail d'un autre rôle.

### Architect (Serena) — étape plan
Aucun code, aucun fichier hors `ISA.md`. D'abord, via `ISATool.ts replace` : si « Transcription complète » figure encore dans « Out of Scope », retire-la, ou limite-la en précisant que l'essai ISC-6 est autorisé ; puis reprends ISC-6 dans le plan actif partout où il est reporté en Phase 2 (reports, vagues, tableau de preuves, Dispatch Map). Laisse ISC-4, ISC-12 et le seuil `jingle` en Phase 2. Consigne la décision datée de Papa dans Decisions, sans réécrire les anciennes. Ajoute ensuite au plan, via ISATool, l'essai ISC-6 en petites tâches : fichiers à créer sous `scripts/corpus/`, modèles retenus et licence, budget CPU chiffré (4 cœurs, 90 min au total), protocole sans fuite, critère d'arrêt, test de preuve, responsable. Fixe AVANT la mesure ce qui ferait continuer ou abandonner la piste. Termine par « PLAN: COMPLET ».

### Engineer / Forge — étape build
**Autorisation de Papa (2026-12-23) :** le plan de Serena autorise l'essai ISC-6 par le texte. La ligne « Transcription complète », si elle figure encore dans « Out of Scope », ne bloque ni cet essai ni sa relecture : Serena la corrigera à sa prochaine étape. Ne modifie pas le plan toi-même.
**Reprise :** un agent de build précédent a pu s'arrêter sans rien produire, à cause d'un ancien contrôle depuis retiré. Regarde ce qui est déjà committé sur la branche. S'il n'y a ni script d'essai ni rapport ISC-6, fais l'essai complet décrit ci-dessous. S'il est commencé, continue-le sans le refaire. Ne termine pas en `pass` si aucune variante n'a été mesurée.
**Interdits absolus :** lire, transcrire ou prédire un des 36 fichiers de test (assertion au début du script, `data/annotation/fr04-lots/split.json`) ; utiliser le label humain d'un autre segment, même voisin ; utiliser `reserve-banc.json`.
1. Données : segments `parole` d'entraînement de `fr04-lots/manifest-review-750-r2.json` (les 260 notés) et de `fr04-lots/train-extra/` (entraînement seulement, si `emission_type` est renseigné).
2. Mêmes 5 plis par fichier que la mesure audio, pour comparer : fonction `folds` de `tools/mesures/cv.py`, à lire avec `git show origin/tools/mesures-cv:tools/mesures/cv.py`.
3. Chronomètre d'abord 10 segments, puis choisis la taille de modèle qui tient dans 45 min. Limite à 20 s par segment si besoin, et dis-le. Le texte reste dans `/tmp`, jamais dans le dépôt ni dans les journaux.
4. Publie l'utilisable : part de segments sans texte, langue détectée (répartition), débit de mots. La probabilité de langue est elle-même un indice pour `priere`.
5. Variantes, réglages choisis dans le pli : T1 n-grammes de caractères + régression logistique ; T2 représentation de phrase + régression logistique ; T3 meilleure variante + langue et débit ; T4 T3 + texte des autres segments du MÊME fichier, sans leurs labels. Ensuite seulement, s'il reste du temps, un modèle wolof sur les segments non reconnus en français ou en arabe.
6. Pour chacune : exactitude (k/n, IC Wilson 95 %), rappel par type, écart apparié avec les références de même entraînement (49,6 et 53,1 % sans le lot B ; 54,6 et 54,2 % avec), temps CPU par heure d'audio.
Rapport : `MEMORY/WORK/2026-11-02-fr-04-segmentation/asr-isc6-2026-12-23.md`, chiffres agrégés seulement, committé après chaque variante. Conclus : continuer, changer de modèle ou abandonner, selon le critère fixé au plan.

### Verify et Max — relecture
La ligne « Transcription complète » encore présente dans « Out of Scope » n'est pas un motif de blocage : Papa a autorisé l'essai ISC-6.
Lecture seule. Cherche d'abord : fuite entre plis ou depuis les fichiers de test, label d'un voisin utilisé comme indice, réglage choisi sur les segments notés, texte transcrit dans le dépôt ou les journaux, licence non vérifiée. Recalcule au moins un score depuis le script. ISC-6 reste ouvert quoi qu'il arrive.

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
