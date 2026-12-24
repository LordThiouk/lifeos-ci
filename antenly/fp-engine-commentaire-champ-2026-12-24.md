# Second commentaire du seuil de score actif (doc du champ), valeur inchangée (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `2d4aab7406f65616e88423d051f4fd94580a762c`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie ni le script ni le correctif à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "a1bd1703653f3002be31e1440d0ba4f017d1001c9ac98285548ddad2f92d51fc  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : toucher l'ISA ou le carry, modifier un autre fichier, lancer un build, un test ou une revue, réécrire l'historique,
pousser, merger, afficher un secret. Si la commande s'arrête, ne corrige rien et ne contourne rien : écris
`{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris
`{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=2d4aab7406f65616e88423d051f4fd94580a762c
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
P=$(mktemp); awk '/^#PATCH-DEBUT#$/{f=1;next}/^#PATCH-FIN#$/{f=0}f' "$PROMPT" > "$P"
[ "$(sha256sum "$P" | cut -c1-64)" = 44943755afaebfce8a8d6fb8cb74a5bec91f8a9fa3c469ab3c8b125f0cab2368 ] || stop "correctif altéré"
git apply --check "$P" || stop "correctif inapplicable"
git apply "$P"
[ -z "$(git diff --name-only | grep -vE '^engine/crates/antenly-core/src/config\.rs$')" ] || stop "fichier inattendu"
moi() { git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "$1"; }
git add engine/crates/antenly-core/src/config.rs; moi "docs(engine): doc exacte du champ score_threshold, valeur inchangée"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre à la fin"
[ -z "$(git diff --name-only "$BASE" HEAD -- MEMORY)" ] || stop "ISA touchée"
[ -z "$(git diff "$BASE" HEAD | grep -E '^[-+]' | grep -vE '^(---|\+\+\+|[-+] *//)')" ] || stop "autre chose qu'un commentaire"
grep -q '^    score_threshold: 0.107969,$' engine/crates/antenly-core/src/config.rs || stop "valeur du seuil changée"
! grep -rnE 'recall at( |$)|keeps recall' engine --include=*.rs --include=*.md || stop "mention de rappel à relire"
[ "$(git diff --numstat "$BASE" HEAD | cut -f1,2 | tr '\t' ' ')" = "3 3" ] || stop "nombre de lignes changé"
git log --oneline --stat "$BASE"..HEAD
echo "ARBRE $(git rev-parse HEAD^{tree})"
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#

## Correctif (extrait automatiquement)

#PATCH-DEBUT#
diff --git a/engine/crates/antenly-core/src/config.rs b/engine/crates/antenly-core/src/config.rs
index bccfe85a..59d0f816 100644
--- a/engine/crates/antenly-core/src/config.rs
+++ b/engine/crates/antenly-core/src/config.rs
@@ -36,9 +36,9 @@ pub struct ExtractionConfig {
     pub min_concordant_frames: u32,
     /// Gate B (ISC-15): minimum ratio of matching hashes.
     pub min_ratio: f64,
-    /// Score threshold calibrated on our own labelled bench (ISC-13). The value
-    /// is the point of the published recall/precision curve that keeps recall at
-    /// 1.0 while maximising precision; no competitor value is imported.
+    /// Score threshold calibrated on our own labelled bench (ISC-13). It is kept
+    /// stricter than the point the ISC-13 sweep picks and trades some recall on
+    /// that bench for safety (see `ACTIVE`); no competitor value is imported.
     pub score_threshold: f32,
     /// Temporal verification: number of equal time buckets over the query.
     pub time_buckets: u32,
#PATCH-FIN#
