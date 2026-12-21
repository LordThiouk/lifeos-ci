# Task — Corriger les 11 références de chemins de l'ISA fr-01 qui bloquent Max global

## Contexte
Dépôt \`LordThiouk/antenly\`, branche \`isa/fr-01-vera-2026-11-26\` (PR #53).
Fichier cible : \`MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md\` (HEAD de départ attendu : \`410e7e46\` ou plus récent).

Le run \`max-global\` lifeos-ci \`50767777176\` a échoué à l'étape « Contrôles mécaniques sans modèle » :
\`- Preuves : **FAIL** — 52 fichier(s), 11 absent(s), 0 SHA non ancré(s)\`

Les 11 références en échec :
- 3 ambigus (nom court présent plusieurs fois dans l'arbre git) : \`ISA.md\`, \`fullrun-carry.json\`, \`manifest.json\`
- 8 absents : \`tests/ingest/test_media_type_detect.py\` (vrai chemin : \`api/tests/ingest/test_media_type_detect.py\`), \`api/tests/ingest/fixtures/manifest.json\`, \`tmp/antenly-icecast-24h.json\`, \`costs.json\`, \`data/ingest/costs.json\`, \`data/ingest/heartbeats.json\`, \`data/ingest/manifest.json\`, \`heartbeats.json\`

## Règle exacte du contrôle (lifeos-ci \`opencode/verify-mech-checks.sh\`, mode global sans \`--feature\`)
1. Seules les **lignes** de \`ISA.md\` qui contiennent \`preuve\` ou \`evidence\` (insensible à la casse) sont lues : \`grep -iE 'preuve|evidence'\`.
2. Sur ces lignes, on extrait tout jeton qui ressemble à un fichier :
   \`([A-Za-z0-9_.@-]+/)+[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)|[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)\`
   puis \`sort -u\`.
3. **Piège jsonl** : la regex n'a pas d'ancre de fin, donc un fichier \`.jsonl\` est capturé comme \`.json\`. C'est l'origine de la plupart des échecs :
   - \`data/ingest/manifest.jsonl\` → \`data/ingest/manifest.json\` (absent)
   - \`data/ingest/heartbeats.jsonl\` → \`data/ingest/heartbeats.json\` (absent)
   - \`data/ingest/costs.jsonl\` → \`data/ingest/costs.json\` (absent)
   - \`api/tests/ingest/fixtures/manifest.jsonl\` (existe, ligne 400/433/450/693) → \`api/tests/ingest/fixtures/manifest.json\` (absent)
   - \`/tmp/antenly-icecast-24h.jsonl\` (ligne 350) → \`tmp/antenly-icecast-24h.json\` (absent)
   - noms nus \`manifest.jsonl\`, \`heartbeats.jsonl\`, \`costs.jsonl\` (lignes 174, 180, 181) → \`manifest.json\` (ambigu : \`data/annotation/freeze-750/manifest.json\`, \`data/annotation/freeze-v1/manifest.json\`), \`heartbeats.json\`, \`costs.json\` (absents)
4. Résolution :
   - jeton avec \`/\` : doit exister exactement dans \`git ls-tree -r --name-only HEAD\`, sinon « absent » ;
   - jeton sans \`/\` : cherché par nom de base ; 1 correspondance = résolu, 0 = « absent », 2 ou plus = « ambigu ».
   - \`ISA.md\` et \`fullrun-carry.json\` nus viennent de « HEAD ne touche qu'ISA.md » / « ISA.md et fullrun-carry.json » (lignes 398, 399, 400, 450, 467, 693).
   - \`tests/ingest/test_media_type_detect.py\` vient de la ligne 319 : \`cd api && uv run pytest tests/ingest/test_media_type_detect.py -q\`.

## Corrections attendues (sens technique conservé, aucune preuve inventée)
- \`ISA.md\` nu → \`MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md\` ; \`fullrun-carry.json\` nu → \`MEMORY/WORK/2026-11-02-fr-01-ingestion-live/fullrun-carry.json\` (vérifier avec \`git ls-files\`).
- Ligne 319 : `cd api && uv run pytest tests/ingest/test_media_type_detect.py -q` → écrire le chemin complet depuis la racine du dépôt : `uv run pytest api/tests/ingest/test_media_type_detect.py -q` (commande équivalente lancée depuis la racine), sans changer le résultat « 7 passed ». Un chemin resté relatif à `api/` serait encore extrait comme `tests/ingest/test_media_type_detect.py`.
- Fichiers \`.jsonl\` (runtime ou fixtures) sur les lignes « preuve/evidence » : reformuler pour que le jeton ne soit plus capturé comme \`.json\`, sans perdre le sens. Forme recommandée : garder le chemin mais écrire l'extension sans point juste avant, par ex. \`data/ingest/manifest au format jsonl\`, \`api/tests/ingest/fixtures/manifest (jsonl)\`, \`/tmp/antenly-icecast-24h (jsonl)\`, \`heartbeats au format jsonl\`, \`costs au format jsonl\`. Vérifier ensuite que le jeton capturé n'est plus un \`.json\` tronqué. Ne pas créer de faux fichier, ne pas cocher ni décocher d'ISC, ne pas changer un résultat de test ou un verdict.
- Ne modifier que ce qui est nécessaire pour ces 11 références. Si après correction une autre référence échoue pour la même raison (jsonl tronqué), la traiter de la même façon.

## Règle d'édition stricte
- Toute modification de \`ISA.md\` passe **uniquement** par \`bun LIFEOS/TOOLS/ISATool.ts replace MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md --old "…" --new "…"\` (LifeOS est cloné par le workflow ; si \`LIFEOS/TOOLS/ISATool.ts\` n'est pas à la racine, le localiser avec \`ls\` sans rien télécharger d'autre).
- \`replace\` exige que \`--old\` apparaisse **exactement une fois** : inclure assez de contexte unique (par ex. le SHA HEAD de la ligne) pour chaque occurrence.
- Jamais d'édition à la main (\`Edit\`/\`Write\`/\`sed\`/\`python\`) : cela casse l'empreinte \`isa_stamp\`.
- Ne pas toucher au frontmatter (\`phase\`, \`progress\`), aux coches, aux signatures HUMAIN.

## Vérifications avant commit
1. \`bun LIFEOS/TOOLS/ISATool.ts verify MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md\` → exit 0 (provenance ok).
2. \`bun LIFEOS/TOOLS/ISAGate.ts MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md\` (ou la syntaxe indiquée par l'outil) → pas d'erreur HARD ; et \`bun LIFEOS/TOOLS/CheckCompleteness.ts\` sur la même ISA si disponible.
3. Rejouer l'extraction mécanique exactement :
   \`\`\`bash
   ISA=MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md
   grep -iE 'preuve|evidence' "$ISA" | grep -oE '([A-Za-z0-9_.@-]+/)+[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)|[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)' | sort -u > /tmp/ev.txt
   git ls-tree -r --name-only HEAD > /tmp/tree.txt
   while read -r p; do case "$p" in */*) git cat-file -e "HEAD:$p" 2>/dev/null || echo "absent : $p";; *) n=$(awk -F/ -v f="$p" '{if ($NF==f) c++} END{print c+0}' /tmp/tree.txt); [ "$n" -eq 0 ] && echo "absent : $p"; [ "$n" -gt 1 ] && echo "ambigu : $p";; esac; done < /tmp/ev.txt
   \`\`\`
   Attendu : **aucune** ligne « absent » ni « ambigu ». Si le script \`opencode/verify-mech-checks.sh\` de lifeos-ci est présent sur le runner, le lancer aussi sans \`--feature\` et vérifier \`Preuves : **PASS**\`.
4. \`git diff --stat\` : seul \`ISA.md\` modifié.

## Commit et push
- Commit sur \`isa/fr-01-vera-2026-11-26\` : \`docs(isa): fix fr-01 evidence path references for max-global mech check [skip ci]\`, puis push sur cette branche uniquement.
- Écrire \`/tmp/task_done.md\` avec en première ligne \`{"status":"pass"}\` (ou \`{"status":"fail"}\` + diagnostic précis), puis : liste des remplacements faits (ligne, avant → après), sortie de \`ISATool verify\`, sortie de la vérification mécanique, SHA du commit poussé.

## Interdictions absolues
- Ne toucher aucun code applicatif, aucun test, aucune donnée.
- Ne pas pousser sur \`main\`, ne pas merger, ne pas ouvrir ni fermer de PR.
- Ne jamais inventer de preuve, de résultat ou de SHA.
