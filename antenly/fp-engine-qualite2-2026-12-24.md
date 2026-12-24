# Moteur d'empreintes : fmt, clippy, ruff et doc (accord explicite de Papa, 2026-12-24, étape 1)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `29f8b5b8012e63c028b3bb4b790c198ae5966a96`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie ni le script ni le correctif à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "79767b6ed5b4dfe491c74dab7024fef9952948332e2b5808afa1285f6d7e14ec  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : toucher l'ISA ou le carry, modifier un autre fichier, lancer un build, un test ou une revue, réécrire l'historique,
pousser, merger, afficher un secret. Si la commande s'arrête, ne corrige rien et ne contourne rien : écris
`{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris
`{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=29f8b5b8012e63c028b3bb4b790c198ae5966a96
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
P=$(mktemp); awk '/^#PATCH-DEBUT#$/{f=1;next}/^#PATCH-FIN#$/{f=0}f' "$PROMPT" > "$P"
[ "$(sha256sum "$P" | cut -c1-64)" = 1bbf82c8000028a1835391bdd303dde855ef203fb3641194013faf88ac7a991b ] || stop "correctif altéré"
git apply --check "$P" || stop "correctif inapplicable"
git apply "$P"
[ -z "$(git diff --name-only | grep -vE '^engine/crates/')" ] || stop "fichier inattendu"
moi() { git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "$1"; }
git add engine/crates; moi "style(engine): clippy de Rust 1.100, sans changement de comportement"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre à la fin"
[ -z "$(git diff --name-only "$BASE" HEAD -- MEMORY)" ] || stop "ISA touchée"
git log --oneline --stat "$BASE"..HEAD
echo "ARBRE $(git rev-parse HEAD^{tree})"
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#

## Correctif (extrait automatiquement)

#PATCH-DEBUT#
diff --git a/engine/crates/antenly-core/src/audio.rs b/engine/crates/antenly-core/src/audio.rs
index 003d42a..4851dc4 100644
--- a/engine/crates/antenly-core/src/audio.rs
+++ b/engine/crates/antenly-core/src/audio.rs
@@ -102,8 +102,10 @@ pub fn wav_samples_mono_8k(bytes: &[u8]) -> Result<WavSamples<'_>, AudioError> {
     let samples = match (format, bits) {
         (1, 16) => WavSamples::Pcm16(&data[..data.len() & !1]),
         (3, 32) => WavSamples::Float(
-            data.chunks_exact(4)
-                .map(|c| f32::from_le_bytes([c[0], c[1], c[2], c[3]]) as f64)
+            data.as_chunks::<4>()
+                .0
+                .iter()
+                .map(|c| f32::from_le_bytes(*c) as f64)
                 .collect(),
         ),
         (f, b) => {
@@ -135,8 +137,8 @@ fn pcm16_to_f64(data: &[u8]) -> Vec<f64> {
             return samples;
         }
     }
-    for (i, c) in data.chunks_exact(2).enumerate() {
-        samples[i] = i16::from_le_bytes([c[0], c[1]]) as f64 / 32_768.0;
+    for (i, c) in data.as_chunks::<2>().0.iter().enumerate() {
+        samples[i] = i16::from_le_bytes(*c) as f64 / 32_768.0;
     }
     samples
 }
diff --git a/engine/crates/antenly-core/src/extract.rs b/engine/crates/antenly-core/src/extract.rs
index 31b1cec..4a521b2 100644
--- a/engine/crates/antenly-core/src/extract.rs
+++ b/engine/crates/antenly-core/src/extract.rs
@@ -265,8 +265,10 @@ impl Pcm<'_> {
     fn to_f64(self) -> Vec<f64> {
         match self {
             Pcm::I16(b) => b
-                .chunks_exact(2)
-                .map(|c| f64::from(i16::from_le_bytes([c[0], c[1]])) / 32_768.0)
+                .as_chunks::<2>()
+                .0
+                .iter()
+                .map(|c| f64::from(i16::from_le_bytes(*c)) / 32_768.0)
                 .collect(),
             Pcm::F64(s) => s.to_vec(),
         }
@@ -686,7 +688,7 @@ impl<'p> Extractor<'p> {
                 )
             };
             let quarter = twiddle(&stages[1][1]);
-            for (g, from) in self.plan.order.chunks_exact(4).enumerate() {
+            for (g, from) in self.plan.order.as_chunks::<4>().0.iter().enumerate() {
                 let (a, b) = cross(sample(&from[0]), sample(&from[1]));
                 let (c, d) = cross(sample(&from[2]), sample(&from[3]));
                 let (a, c) = cross(a, c);
diff --git a/engine/crates/antenly-core/src/fft.rs b/engine/crates/antenly-core/src/fft.rs
index 256cc62..a461253 100644
--- a/engine/crates/antenly-core/src/fft.rs
+++ b/engine/crates/antenly-core/src/fft.rs
@@ -86,8 +86,7 @@ impl Fft {
         let n = self.n;
         debug_assert_eq!(re.len(), n);
         debug_assert_eq!(im.len(), n);
-        for i in 0..n {
-            let j = self.rev[i];
+        for (i, &j) in self.rev.iter().enumerate().take(n) {
             if j > i {
                 re.swap(i, j);
                 im.swap(i, j);
@@ -570,8 +569,8 @@ mod tests {
             ref_re[k] = input[2 * k] * window[2 * k];
             ref_im[k] = input[2 * k + 1] * window[2 * k + 1];
         }
-        for i in 0..m {
-            let j = fft.rev[i] >> 1;
+        for (i, &rev) in fft.rev.iter().enumerate().take(m) {
+            let j = rev >> 1;
             if j > i {
                 ref_re.swap(i, j);
                 ref_im.swap(i, j);
diff --git a/engine/crates/antenly-core/src/groups.rs b/engine/crates/antenly-core/src/groups.rs
index 309735e..23500da 100644
--- a/engine/crates/antenly-core/src/groups.rs
+++ b/engine/crates/antenly-core/src/groups.rs
@@ -749,9 +749,9 @@ pub fn group_references(refs: &[RefEntry], postings: &PostingTable) -> Vec<u32>
     }
     // Component number of a class is the smallest reference index it holds.
     let mut comp_min: Vec<u32> = classes.rep.clone();
-    for c in 0..n {
+    for (c, &rep) in classes.rep.iter().enumerate().take(n) {
         let root = root(&mut parent, c as u32) as usize;
-        comp_min[root] = comp_min[root].min(classes.rep[c]);
+        comp_min[root] = comp_min[root].min(rep);
     }
     // Copies that pair with no other class share a group only if the rule
     // accepts them against each other, that is the class against itself.
diff --git a/engine/crates/antenly-core/src/index.rs b/engine/crates/antenly-core/src/index.rs
index 81260a1..88c85c4 100644
--- a/engine/crates/antenly-core/src/index.rs
+++ b/engine/crates/antenly-core/src/index.rs
@@ -673,7 +673,9 @@ fn decode_postings(data: &[u8]) -> Cow<'_, [Posting]> {
         }
     }
     let word = |b: &[u8]| u32::from_le_bytes([b[0], b[1], b[2], b[3]]);
-    data.chunks_exact(8)
+    data.as_chunks::<8>()
+        .0
+        .iter()
         .map(|b| Posting {
             ref_idx: word(&b[..4]),
             anchor: word(&b[4..]),
#PATCH-FIN#
