# ISA catalogue de référence : décisions de Papa du 2026-12-25

Dépôt antenly, branche `isa/reference-catalog-2026-12-25` (PR #103), tête attendue `69745bacd7b0573529a59fad4aafe3e3ea8e4416`.
Une seule action : exécuter **tel quel** le script ci-dessous, une fois, depuis la racine du dépôt antenly. Rien d'autre.

Interdits : cocher ou décocher une ISC, modifier un autre fichier, éditer l'ISA autrement que par ces commandes, lancer un build, un
test ou une revue, toucher à `fullrun-carry.json`, réécrire l'historique, pousser, merger, afficher un secret. Si le script s'arrête,
ne le corrige pas : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.

```bash
bash <<'SCRIPT'
export OUTIL="$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)"
[ "$(git rev-parse HEAD)" = 69745bacd7b0573529a59fad4aafe3e3ea8e4416 ] || { echo "tête inattendue"; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
set -eEuo pipefail
ISA=MEMORY/WORK/2026-11-02-reference-catalog/ISA.md
trap 'git checkout -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
cat > /tmp/decisions.md <<'DEC'
- 2026-12-25 (décision Papa) — périmètre : aucun report en phase 2. Les 14 critères ISC-1 à ISC-14 restent tous en phase 1. Aucun critère coché par ces décisions.
- 2026-12-25 (décision Papa) — sources et licences (ISC-12) : sources qualifiées pour la production = MusicBrainz (dump statique sous CC0 uniquement, jamais le serveur MusicBrainz sous GPLv2), FMA (106 574 titres, amorçage des empreintes et de l'échelle) et dépôts directs (labels, artistes, SODAV, DDEX). radio.sn est une source de découverte de métadonnées et de playlists locales (titres et durées des radios sénégalaises). Le schéma sépare strictement les niveaux de source (`source_tier` : `prod_verified`, `discovery_metadata`, `pilot_unverified`) ; 0 ingestion en production depuis une source sans licence vérifiée et datée.
- 2026-12-25 (décision Papa) — stockage (ISC-1, ISC-6, ISC-11) : empreintes au format du moteur `ANTLIDX2`. Index d'empreintes et métadonnées dans un dépôt Hugging Face privé (quota gratuit de 100 Go annoncé, Parquet et archives `.idx`), jamais public, jamais d'audio commercial brut. ISC-11 : volume réellement mesuré sur 1 h d'audio avec `ANTLIDX2`, puis extrapolation chiffrée à 3 000 000 de références avec sa marge ; aucun chiffre inventé.
- 2026-12-25 (décision Papa) — fusions et métadonnées (ISC-7, ISC-10, ISC-14) : une fusion est approuvée par le rôle `admin` ou `catalog_reviewer` (cohérent avec fr-14-multi-tenant-roles) ; 0 fusion automatique irréversible, 100 % journalisées. JSON Schema versionné : ISRC, ISWC, DDEX et CWR dans un espace de noms déclaré, 2 versions cohabitent, clé inconnue rejetée en 422. Identifiant de droits persisté à plat sur la référence et rendu sans jointure.
- 2026-12-25 (décision Papa) — couverture (ISC-5, ISC-13) : `antenly_api.eval.catalog_coverage` est implémenté en entier (`--corpus=capture-corpus-24h` et `--by-subpopulation` pour mbalax et wolof), avec un seuil explicite par sous-population et un échec bloquant si une sous-population est à 0 % ou sous son seuil. Aucun critère coché sans preuve.
DEC
avant=$(grep -E '^ *- \[[ xX]\]' "$ISA" | sha256sum)
# Tampon hérité périmé (34 ISA sur 37, clé antérieure) : on contrôle le contenu, identique à main ; append retamponne.
[ "$(git hash-object "$ISA")" = 4563d19e53793e732cf0add1853c1f8466bbc469 ]
bun "$OUTIL" append "$ISA" --section "Decisions" --file /tmp/decisions.md
bun "$OUTIL" verify "$ISA"
[ "$avant" = "$(grep -E '^ *- \[[ xX]\]' "$ISA" | sha256sum)" ]
[ "$(git diff --name-only)" = "$ISA" ]
[ "$(git diff --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "7 2" ]
trap - ERR
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(reference-catalog): décisions Papa du 2026-12-25 (sources, stockage, fusions, couverture)"
git show --stat HEAD | tail -3
SCRIPT
```

Écris ensuite `/tmp/task_done.md` : première ligne `{"status":"pass"}`, puis la sortie brute du script. Arrête-toi là.
