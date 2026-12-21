# Task — Qualifier la dernière référence courte ambiguë `fullrun-carry.json` dans l'ISA fr-01

## Contexte
Dépôt `LordThiouk/antenly`, branche `isa/fr-01-vera-2026-11-26` (PR #53).
Fichier cible : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` (HEAD de départ attendu : `ad6a8faa` ou plus récent).

Le run `max-global` lifeos-ci `50809870046` a échoué à l'étape « Contrôles mécaniques sans modèle » ; il restait une référence ambiguë : le nom court `fullrun-carry.json`.

État constaté sur la branche (2026-12-21) : `fullrun-carry.json` apparaît sur 5 lignes de `ISA.md` :
- ligne 400 : déjà qualifiée `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/fullrun-carry.json` (ne pas toucher) ;
- lignes 695, 696, 697, 698 : nom court non qualifié, dans la formule « HEAD ne touche que MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md et fullrun-carry.json ». Ces 4 lignes contiennent « preuve », donc elles sont lues par le contrôle mécanique, qui classe le nom court comme ambigu.

Le fichier réel existe bien à `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/fullrun-carry.json` (vérifier avec `git ls-files`).

## Correction attendue
- Sur `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`, remplacer toute occurrence courte non qualifiée de `fullrun-carry.json` (sur les lignes contenant `preuve` ou `evidence`, et partout où le chemin complet manque) par `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/fullrun-carry.json`.
- Ne pas doubler le préfixe sur une occurrence déjà qualifiée.
- Sens technique conservé : ne changer aucun résultat de test, aucun verdict, aucune coche, aucun SHA. Aucune preuve inventée.

## Règle d'édition stricte
- Toute modification de `ISA.md` passe **uniquement** par `bun LIFEOS/TOOLS/ISATool.ts replace MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md --old "…" --new "…"` (si `LIFEOS/TOOLS/ISATool.ts` n'est pas à la racine, le localiser avec `ls` sans rien télécharger d'autre).
- `replace` exige que `--old` apparaisse **exactement une fois** : inclure assez de contexte unique (par ex. le nom du rôle et le SHA HEAD de la ligne) pour chaque occurrence.
- Jamais d'édition directe à la main (`Edit`/`Write`/`sed`/`python`) : cela casse l'empreinte `isa_stamp`.
- Ne pas toucher au frontmatter (`phase`, `progress`), aux coches, aux signatures HUMAIN.

## Vérifications avant commit
1. `bun LIFEOS/TOOLS/ISATool.ts verify MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` → exit 0 (provenance ok).
2. `bun LIFEOS/TOOLS/ISAGate.ts MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md` (ou la syntaxe indiquée par l'outil) → pas d'erreur HARD.
3. Vérifier qu'il ne reste plus aucun `fullrun-carry.json` sans préfixe `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/` :
   ```bash
   ISA=MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md
   grep -n 'fullrun-carry\.json' "$ISA" | grep -v 'MEMORY/WORK/2026-11-02-fr-01-ingestion-live/fullrun-carry\.json' ; echo "reste non qualifié (vide attendu ci-dessus)"
   grep -noE '[^ /]*fullrun-carry\.json' "$ISA" | sort | uniq -c
   ```
   Attendu : aucune ligne listée, et toutes les occurrences précédées du préfixe complet.
4. Rejouer l'extraction mécanique exactement :
   ```bash
   grep -iE 'preuve|evidence' "$ISA" | grep -oE '([A-Za-z0-9_.@-]+/)+[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)|[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)' | sort -u > /tmp/ev.txt
   git ls-tree -r --name-only HEAD > /tmp/tree.txt
   while read -r p; do case "$p" in */*) git cat-file -e "HEAD:$p" 2>/dev/null || echo "absent : $p";; *) n=$(awk -F/ -v f="$p" '{if ($NF==f) c++} END{print c+0}' /tmp/tree.txt); [ "$n" -eq 0 ] && echo "absent : $p"; [ "$n" -gt 1 ] && echo "ambigu : $p";; esac; done < /tmp/ev.txt
   ```
   Attendu : aucune ligne « ambigu : fullrun-carry.json ». Signaler (sans les corriger sauf si c'est le même problème de nom court) toute autre ligne « absent » ou « ambigu » restante. Si le script `opencode/verify-mech-checks.sh` de lifeos-ci est présent sur le runner, le lancer aussi sans `--feature`.
5. `git status --porcelain` et `git diff --stat` : seul `ISA.md` modifié.

## Commit et push
- Commit sur `isa/fr-01-vera-2026-11-26` : `docs(isa): qualify fullrun-carry.json references in fr-01 ISA for max-global mech check [skip ci]`, puis push sur cette branche uniquement.
- Écrire `/tmp/task_done.md` avec en première ligne `{"status":"pass"}` (ou `{"status":"fail"}` + diagnostic précis), puis : liste des remplacements faits (ligne, avant → après), sortie de `ISATool verify`, sortie de `ISAGate`, sortie des vérifications 3 et 4, SHA du commit poussé.

## Interdictions absolues
- Ne toucher aucun code applicatif, aucun test, aucune donnée, ni `fullrun-carry.json` lui-même.
- Ne pas pousser sur `main`, ne pas merger, ne pas ouvrir ni fermer de PR.
- Ne jamais inventer de preuve, de résultat ou de SHA.
