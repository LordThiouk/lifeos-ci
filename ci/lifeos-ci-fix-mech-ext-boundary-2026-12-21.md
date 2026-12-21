# Correctif générique : borne de fin d'extension dans opencode/verify-mech-checks.sh

Dépôt : LordThiouk/lifeos-ci — branche de travail : `fix/mech-check-ext-boundary` (déjà créée depuis main).
Ne jamais pousser sur `main`/`master`, ne jamais merger, ne jamais ouvrir de PR vers main sans demande.

## Problème
Dans `opencode/verify-mech-checks.sh`, ligne 275 (mode global, sans `--feature`), l'extraction des chemins de preuve est :

```
ev_paths=$(grep -iE 'preuve|evidence' "$isa" 2>/dev/null | grep -oE '([A-Za-z0-9_.@-]+/)+[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)|[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)' 2>/dev/null | sort -u || true)
```

Il n'y a aucune borne après l'extension : une référence `….jsonl` est donc extraite comme `….json`, puis signalée « absente » (faux échec mécanique du contrôle « Preuves »).

## À faire
1. Corriger cette extraction pour qu'une extension ne soit reconnue que si elle se termine à une borne de fin de jeton (le caractère suivant n'est ni lettre, ni chiffre, ni `_`). La commande utilisée est `grep -oE` (ERE POSIX, **sans** lookahead `(?!…)`) : utiliser un équivalent portable, par exemple extraire le chemin suivi d'un caractère non-mot ou de la fin de ligne puis retirer ce caractère final, ou `grep -oP` avec `(?![A-Za-z0-9_])` seulement si `grep -P` est garanti sur les runners. Ne pas se contenter d'ajouter `jsonl` à la liste : le correctif doit être générique pour toute extension plus longue (`.jsonl`, `.tsx` vs `.ts`, `.jsx` vs `.js`, `.mdx` vs `.md`, etc.).
2. Correctif 100 % générique : aucun nom de produit, de chemin métier ou d'ISC en dur, ni dans le script ni dans le test.
3. Ajouter un test unitaire générique dans la suite existante `opencode/tests/verify-mech-checks-test.sh` (mode global, sans `--feature`) : une ISA dont une ligne de preuve cite un fichier `.jsonl` réellement présent dans le dépôt de test ne doit PAS produire un `.json` absent (evidence PASS, missing 0) ; vérifier aussi que les vrais fichiers `.json`, `.py`, `.ts` présents restent reconnus (PASS) et qu'un vrai `.json` absent reste signalé absent (FAIL). Si tu crées un nouveau fichier `*-test.sh`, l'ajouter à la liste explicite de `opencode/tests/run-all.sh`.
4. Exécuter `bash opencode/tests/run-all.sh` et `bash opencode/tests/verify-mech-checks-test.sh`, et vérifier que tout passe à 100 % (colle la sortie brute dans le résumé) avant de committer.
5. Committer et pousser uniquement sur `fix/mech-check-ext-boundary`.

## Résumé attendu
SHA du commit poussé, diff du correctif, et sortie brute des tests.
