# Tâche : galass-j2-rider-ms — rejouer les preuves puis cocher si vert (max 4 ticks)

Dépôt : LordThiouk/Galass_Rider
Branche (travaillée telle quelle) : `integration/rider-ms-lot-20261129`
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`
Candidats : ISC-F4-28, ISC-F4-29, ISC-F4-31, ISC-F4-34 (4 au plus).

## Règle d'or
Une case n'est cochée QUE si sa preuve a été rejouée ici, verte, sur le SHA de la branche (HEAD = SHA d'intégration). Si la preuve ne peut pas tourner (outil absent, test introuvable, test rouge, doute) : tu NE coches PAS, tu écris pourquoi dans le rapport. Ne pas reprendre les commits a7d58fc9, e7b36f80, c8c0d76a.

## Interdit
- Aucune édition à la main de l'ISA, aucun code, aucun autre fichier modifié (hors fichiers EV sous `MEMORY/WORK/20261006-galass-rider-multistop/_ephemeral/EV-j2-20261130/`).
- Aucun `untick`, aucun `human-tick`, aucun append/replace. Bridge-B7 n'est pas touché.
- Jamais de push sur main/master, de force-push, de merge, de suppression de branche, de déploiement.
- N'affiche jamais de token, de passphrase, ni d'adresse du staging.
- Recherches : exclure `node_modules`, `.git`, `build`, `.dart_tool`. Arrête-toi après deux recherches vides.

## Outil
`LIFEOS/TOOLS/ISATool.ts` du clone lifeos de référence, avec `bun`. Lis d'abord `bun <ISATool> --help` (ou l'aide de la sous-commande `tick`) pour la syntaxe exacte du tick et de la preuve (evidence).

## Marche à suivre
1. `git rev-parse HEAD` (= SHA d'intégration, à citer comme preuve) et `git status`.
2. `bun <ISATool> verify <ISA>`. Échec : ne fais rien, rapporte, arrête-toi.
3. Sauvegarde la liste des ID avant : `grep -oE "ISC-[A-Za-z0-9.-]+" <ISA> | sort -u > /tmp/ids-before.txt`.
4. Vérifie que `flutter` est disponible (`flutter --version`). S'il est absent : aucun tick des cases qui demandent un test Flutter, rapporte-le, va à l'étape 7.
5. Pour chaque candidat, lis son texte dans l'ISA (falsifier + classe de preuve) et rejoue la preuve :
   - F4-28, F4-29 : le contrat/golden cité dans leur texte (`flutter test <fichier>`).
   - F4-31 : le golden `test/goldens/rider/course_active_avant_prise_en_charge.png` doit exister, et le test contrat qui l'utilise doit être vert (SOS présent, aucune animation de recherche).
   - F4-34 : tests `multistop_pusher_test` et `push_notification_service_test` (séquence B puis C, doublon même type sans effet, nouvelle course qui ré-alerte, hors geofence silencieux). La partie « e2e device » du texte n'est pas rejouable ici : si le critère exige l'e2e device pour être coché, NE COCHE PAS F4-34.
   Enregistre la sortie de chaque test vert dans un fichier EV (`EV-j2-20261130/<ISC>.txt`, sans secret).
6. Pour chaque preuve verte : `tick` via ISATool avec, en preuve, le SHA d'intégration + le chemin du fichier EV.
7. `bun <ISATool> verify <ISA>`. Échec : ne commit pas, rapporte, arrête-toi.
8. Liste des ID après : `grep -oE ... | sort -u > /tmp/ids-after.txt` puis `diff /tmp/ids-before.txt /tmp/ids-after.txt` (attendu : vide).
9. S'il y a eu au moins un tick : un seul commit, message exact `chore(isa): J2 rider MS ticks` (ISA + fichiers EV). L'enveloppe CI poussera en fast-forward. Sinon aucun commit.

## Rapport final (obligatoire)
- SHA de départ (intégration) et SHA du commit (s'il y en a un)
- verify avant / après ; progress avant / après
- pour chaque candidat : TICK ou PAS TICK + raison + commande de test et résultat (tests/échecs)
- diff des ID avant/après (doit être vide)
- ligne finale exacte : `J2 RESULT: <n> ticks` 
