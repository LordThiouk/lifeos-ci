# Correctif générique : résoudre un nom de fichier court en priorité dans le dossier de l'ISA (opencode/verify-mech-checks.sh)

Dépôt : LordThiouk/lifeos-ci — branche de travail : `fix/mech-check-isa-dir-resolve` (déjà créée depuis main).
Ne jamais pousser sur `main`/`master`, ne jamais merger, ne jamais ouvrir de PR vers main sans demande.

## Problème
Dans `opencode/verify-mech-checks.sh`, la résolution des preuves dont le chemin est un simple nom de fichier (sans `/`) se fait dans le bloc `*)` des lignes 298 à 318 :

```
298:    *)
299:      # Nom de fichier sans chemin : recherche par basename dans l'arbre HEAD.
300:      ev_matches=$(printf '%s\n' "$ev_all_files" | awk -F/ -v f="$p" '{n=split($0,a,"/"); if (a[n]==f) print}')
...
304:        ev_notes+=("résolu : $p -> $ev_matches")
...
316:        ev_notes+=("ambigu : $p -> $(printf '%s' "$ev_matches" | tr '\n' ',' | sed -E 's/,$//;s/,/, /g')")
```

Le nom court est toujours cherché dans tout l'arbre (`ev_all_files`, ligne 281 : `git -C "$repo" ls-tree -r --name-only HEAD`). Si le même nom existe dans plusieurs dossiers du dépôt, il est signalé « ambigu : … » et le contrôle « Preuves » échoue, même quand le fichier est présent juste à côté de l'ISA (`ISA.md`) qui le cite. C'est un faux échec : un nom court cité par une ISA désigne naturellement le fichier voisin de cette ISA.

## À faire
1. Dans ce bloc `*)` (lignes 298–318), avant la recherche globale par basename, vérifier **en priorité** si le nom court `$p` existe comme fichier versionné juste à côté de l'ISA, c'est-à-dire au chemin `$(dirname "$isa")/$p`, ramené en chemin relatif à la racine de `$repo` (attention : `$isa` peut être un chemin absolu ou relatif ; normaliser les deux chemins, par ex. avec `cd … && pwd -P` ou `realpath`, avant de calculer le relatif).
   - Si ce fichier voisin est présent dans l'index HEAD (par ex. `git -C "$repo" cat-file -e "HEAD:<relatif>"`), le considérer résolu sans ambiguïté sur ce fichier voisin et ajouter une note de type `résolu : $p -> <chemin relatif voisin>` (ou une variante claire indiquant le dossier de l'ISA). Ne pas compter de manquant, ne pas mettre `critical=1`.
   - Seulement si le fichier n'existe pas dans le dossier de l'ISA (ou si le dossier de l'ISA est hors du dépôt `$repo`), garder **tel quel** le comportement actuel : recherche globale par basename, une correspondance -> résolu, zéro -> dépôt annexe puis « absent », plusieurs -> « ambigu ».
   - Les chemins complets (branche `*/*`, lignes 285–297) restent inchangés.
2. Règle 100 % générique : aucun nom de produit, de fichier précis (par ex. un nom de fichier d'état ou de carry), de dossier métier ou d'ISC codé en dur, ni dans le script ni dans les tests. La logique ne dépend que de `$isa`, `$repo` et `$p`.
3. Ajouter deux tests unitaires génériques dans la suite existante `opencode/tests/verify-mech-checks-test.sh`, sur le modèle des tests 10/11 (lignes ~203–231), avec des noms de fichiers inventés pour le test, et avec l'ISA placée **dans** un sous-dossier du dépôt de test (puis `git add -A && git commit`) :
   1. un nom court présent dans le dossier de l'ISA ET dans au moins un autre dossier du dépôt : le contrôle « Preuves » doit être PASS (`evidence.status=="PASS"`, `missing==0`) et le rapport ne doit pas contenir `ambigu : <nom>` ; vérifier que la note de résolution pointe vers le fichier du dossier de l'ISA ;
   2. un nom court absent du dossier de l'ISA mais présent dans deux autres dossiers du dépôt : il doit rester signalé `ambigu : <nom>` et FAIL (`evidence.status=="FAIL"`, `missing>=1`).
   Les tests existants (ISA hors du dépôt, tests 10, 11, 12) doivent continuer à passer.
4. Exécuter `bash opencode/tests/run-all.sh` et `bash opencode/tests/verify-mech-checks-test.sh`, et vérifier que tout passe à 100 % (colle la sortie brute dans le résumé) avant de committer.
5. Committer et pousser uniquement sur `fix/mech-check-isa-dir-resolve` (jamais `main`, aucun merge).

## Résumé attendu
SHA du commit poussé, diff du correctif, et sortie brute des tests.
