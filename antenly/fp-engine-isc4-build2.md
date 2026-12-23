# Antenly fp-engine — ISC-4, reprise du build (Papa, 2026-12-23)

Dépôt antenly, branche produit `isa/fp-engine-2026-12-21` (tête `ef92f6d`, moteur r5). ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`. Étape **build seulement** : pas de vera, pas de Serena. Un seul sujet : ISC-4, ingestion et requête. Agents concernés, l'un après l'autre : Engineer, Anvil, Forge.

## Départ obligatoire
Le premier agent, avant tout travail : `git merge --ff-only c5c9632c880d78efe3bde5f19e3fee151678d236` (branche `origin/build/ISA/F0-51266871674`). Ce commit contient `43a27704` (regroupement et postings parallèles d'Engineer) puis l'écriture parallèle de l'index, sauvegardée automatiquement. Si l'avance rapide échoue ou si le commit manque, arrête-toi en `fail` avec la raison. Les agents suivants lisent `git log` et continuent ce qui est déjà committé, sans rien refaire.

## Ne perds pas ton travail
Une sauvegarde automatique committe et pousse ta branche pendant que tu travailles. Le build précédent a perdu cinq commits parce que l'agent avait réécrit l'historique. Donc : **jamais** `git reset` vers un ancien commit, `commit --amend`, `rebase` ni `stash`. Un commit `wip(autosave)` reste en place : ajoute tes commits par-dessus. Pour annuler un levier, `git revert` ou un nouveau commit. Mesure les variantes dans une copie sous `/tmp`, et ne modifie l'arbre de travail que lorsque le levier est retenu.

## Leviers, un commit chacun, dans cet ordre
1. **Écriture parallèle de l'index** : relis et termine celle de `c5c9632`.
2. **FFT AVX2**, avec repli scalaire identique au bit près : mêmes opérations dans le même ordre, sans FMA. Détection à l'exécution.
3. **Conversion PCM16 en AVX2** : test exhaustif des 65 536 valeurs contre le chemin scalaire.
4. **Hasher dédié** (splitmix64) pour les clés u64 des postings.
5. **Étapes courtes de la FFT** (longueurs 2 et 4) en AVX2.
   Pour 2 à 5, le travail perdu d'Anvil se lit dans `git show "origin/fullrun-logs/fp-engine-isc4-ingestion-F0-anvil-51266871674:.fullrun/logs/fp-engine-isc4-ingestion-F0-anvil-51266871674.log"`. Sers-t'en comme référence, relis-le et prouve-le de nouveau.
6. **Regroupement quand les doublons s'accumulent** (`groups.rs`) : le coût passait de +7 % à 150 références à +34 % à 589, croissance quadratique. Vise un coût presque proportionnel au nombre de références, y compris quand beaucoup de références sont identiques (écoute de plusieurs jours). Résultat strictement identique à l'algorithme actuel. Mesure à 150, 600 et 2 400 références, avec 0, 50 et 90 % de doublons.
7. **Index ouvert entre les requêtes, lu par morceaux** :
   - lecture par mmap (`memmap2`, MIT/Apache-2.0, à vérifier) ; seules les pages utiles à la requête sont lues, sans reconstruire de table de hachage ni recopier toutes les références au chargement ;
   - si le format sur disque doit changer (table triée des clés avec positions), nouvelle signature de format et refus net des anciens fichiers. La configuration d'empreinte reste `ant-fp-1`, l'empreinte ne change pas ;
   - fichier tronqué ou corrompu : erreur claire, jamais de panique ni de lecture hors limites. Bornes vérifiées à l'ouverture, `unsafe` réduit et commenté ;
   - nouveau mode `antenly --serve <index> --engine landmark --journal <fichier>` : index ouvert une fois, un chemin WAV par ligne sur l'entrée standard, une ligne JSON par réponse, vidée aussitôt, même contenu que le mode à une requête. Un fichier illisible donne une ligne d'erreur JSON et le processus continue. Aucun socket (ISC-6) ;
   - le mode à une requête profite aussi du mmap.
   Preuve : mêmes réponses que `c5c9632` sur les extraits réels ; temps par requête et mémoire résidente avec un index de 42 minutes, puis un index synthétique d'au moins 24 heures.

Si le temps manque, garde cet ordre : un levier fini et prouvé vaut mieux que deux commencés. Le dernier agent dit clairement ce qui reste.

## Point de départ mesuré
- r5, corpus réel, 4 cœurs : ingestion de 30 jours 437 s extrapolées, 673 s sur un cœur.
- P95 réel de r5, un processus par requête : 134 à 149 ms avec un index de 20 Mo, 2 ms sur un index de 60 s de son de synthèse. L'écart vient très probablement du chargement complet de l'index. À 29 Mo par heure, 30 jours feraient environ 21 Go.
- Annoncé par les agents, non confirmé : −24,6 % pour `43a27704`, puis −31,6 % pour les cinq leviers d'Anvil, sur 4 cœurs.

## Preuve exigée à chaque commit
- `cargo test --release` et `pytest engine/tests` verts ; index identique octet pour octet entre un et plusieurs cœurs, et entre chemins AVX2 et scalaire.
- Sur les 1 000 premiers extraits de chaque condition du banc réel (`CORPUS_DIR` monté, `ANTENLY_CORPUS_AUDIO`) : réponses identiques. Un écart, même favorable, s'explique ou s'annule.
- Avant/après sur la même machine, médiane de 9 essais, un cœur puis tous les cœurs, 100 puis environ 600 références. Annule un levier qui ne gagne rien.
- Intouchables : seuils d'admission, critères, `data/annotation/isc2-rebroadcasts/`, règle des deux chiffres ISC-2, pas de règle des deux extraits d'affilée, CQT hors admission et hors index, taille de l'index (+2 % au plus).
- Ne déclare pas ISC-4 atteint : aucune mesure à 8 cœurs ici. La mesure complète sera refaite à part.

## Verify et Max — relecture, si la chaîne va jusque-là
Lecture seule. Cherche d'abord : lecture hors limites sur index corrompu, course entre threads, différence AVX2 / scalaire, regroupement différent de l'ancien, mémoire à 30 jours, licence de `memmap2`, test qui passerait même si le code était faux.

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
