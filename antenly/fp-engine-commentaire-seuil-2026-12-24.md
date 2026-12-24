# Commentaire du seuil de score actif, valeur inchangée (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `9f78f192c73e998651d84e994c00f290e7adee86`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie ni le script ni le correctif à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "2e51465b1758976bf49088d118102a294319200f5935ae04f2c7d0c6675a6d64  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : toucher l'ISA ou le carry, modifier un autre fichier, lancer un build, un test ou une revue, réécrire l'historique,
pousser, merger, afficher un secret. Si la commande s'arrête, ne corrige rien et ne contourne rien : écris
`{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris
`{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=9f78f192c73e998651d84e994c00f290e7adee86
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
P=$(mktemp); awk '/^#PATCH-DEBUT#$/{f=1;next}/^#PATCH-FIN#$/{f=0}f' "$PROMPT" > "$P"
[ "$(sha256sum "$P" | cut -c1-64)" = c1f1392b176e136817613628ea2c8727f1445672a4d199cfc52b959a7a7dbb77 ] || stop "correctif altéré"
git apply --check "$P" || stop "correctif inapplicable"
git apply "$P"
[ -z "$(git diff --name-only | grep -vE '^engine/crates/antenly-core/src/config\.rs$')" ] || stop "fichier inattendu"
moi() { git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "$1"; }
git add engine/crates/antenly-core/src/config.rs; moi "docs(engine): commentaire exact du seuil de score actif, valeur inchangée"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre à la fin"
[ -z "$(git diff --name-only "$BASE" HEAD -- MEMORY)" ] || stop "ISA touchée"
[ -z "$(git diff "$BASE" HEAD | grep -E '^[-+]' | grep -vE '^(---|\+\+\+|[-+] *//)')" ] || stop "autre chose qu'un commentaire"
git log --oneline --stat "$BASE"..HEAD
echo "ARBRE $(git rev-parse HEAD^{tree})"
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#

## Correctif (extrait automatiquement)

#PATCH-DEBUT#
diff --git a/engine/crates/antenly-core/src/config.rs b/engine/crates/antenly-core/src/config.rs
index 22f6b5cf..bccfe85a 100644
--- a/engine/crates/antenly-core/src/config.rs
+++ b/engine/crates/antenly-core/src/config.rs
@@ -90,10 +90,10 @@ pub const ACTIVE: ExtractionConfig = ExtractionConfig {
     min_concordant_frames: 50,
     // Gate B: at least 5 % of query hashes must agree on one delta.
     min_ratio: 0.05,
-    // Calibrated on the home bench (`--sweep-threshold --report-curve`) with
-    // the peak_cap=4 configuration: 0.107969 is the highest swept point that
-    // still keeps recall at 1.0, with precision 1.0. No competitor value is
-    // imported; the probe publishes the curve and the retained value (ISC-13).
+    // Kept from the peak_cap=4 calibration and deliberately stricter than the
+    // 0.036 the ISC-13 sweep picks. Measured on the real bench (9f78f19): 98.92 %
+    // clean recall (ISC-1) and 0/100,000 false positives besides the 85 confirmed
+    // rebroadcasts (ISC-2). No competitor value is imported.
     score_threshold: 0.107969,
     time_buckets: 8,
     min_time_buckets: 4,
#PATCH-FIN#
