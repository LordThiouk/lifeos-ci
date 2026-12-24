# Moteur d'empreintes : fmt, clippy, ruff et doc (accord explicite de Papa, 2026-12-24, étape 1)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `e6e812394108032b47895cfe19e381280090dd3b`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie ni le script ni le correctif à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "1b2b2025d6604073cb3ede1e615f4f9b8bdf0f662649c52aea0ec4dbbd619cd6  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : toucher l'ISA ou le carry, modifier un autre fichier, lancer un build, un test ou une revue, réécrire l'historique,
pousser, merger, afficher un secret. Si la commande s'arrête, ne corrige rien et ne contourne rien : écris
`{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris
`{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=e6e812394108032b47895cfe19e381280090dd3b
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
P=$(mktemp); awk '/^#PATCH-DEBUT#$/{f=1;next}/^#PATCH-FIN#$/{f=0}f' "$PROMPT" > "$P"
[ "$(sha256sum "$P" | cut -c1-64)" = 7ce21c8c44f8dbd39d32e51f78e8dff264c740308ae1d69a022844968db14dff ] || stop "correctif altéré"
git apply --check "$P" || stop "correctif inapplicable"
git apply "$P"
[ -z "$(git diff --name-only | grep -vE '^(engine/crates/|api/src/antenly_api/(eval/fingerprint|licenses)\.py$|docs/fingerprint-density-stability\.md$)')" ] || stop "fichier inattendu"
moi() { git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "$1"; }
git add engine/crates; moi "style(engine): cargo fmt et clippy, sans changement de comportement"
git add api/src; moi "style(api): ruff sur la sonde d'empreintes et l'inventaire des licences"
git add docs; moi "docs(fingerprint): densité et taille d'index remesurées, 29,0 Mo/h"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre à la fin"
[ -z "$(git diff --name-only "$BASE" HEAD -- MEMORY)" ] || stop "ISA touchée"
git log --oneline --stat "$BASE"..HEAD
echo "ARBRE $(git rev-parse HEAD^{tree})"
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#

## Correctif (extrait automatiquement)

#PATCH-DEBUT#
diff --git a/api/src/antenly_api/eval/fingerprint.py b/api/src/antenly_api/eval/fingerprint.py
index e226b5f..85ad8c8 100644
--- a/api/src/antenly_api/eval/fingerprint.py
+++ b/api/src/antenly_api/eval/fingerprint.py
@@ -156,8 +156,8 @@ def real_catalog_segments() -> list[dict]:
     for seg in manifest["segments"]:
         if seg["file"] in catalog_files and _segment_seconds(seg) >= REAL_REF_MIN_SECONDS:
             by_station[seg["station"]].append(seg)
-    for station in by_station:
-        by_station[station].sort(
+    for segments in by_station.values():
+        segments.sort(
             key=lambda sg: (sg.get("class", ""), sg["file"], sg["start_ms"], sg["id"])
         )
     stations = sorted(by_station)
@@ -216,6 +216,7 @@ def _decode_opus_segment(path: Path, start_s: float, dur_s: float) -> np.ndarray
             "-ac", "1", "-ar", str(SR), "-f", "s16le", "-",
         ],
         capture_output=True,
+        check=False,
     )
     if proc.returncode != 0:
         raise ProbeError(
@@ -237,6 +238,7 @@ def _decode_opus_full_int16(path: Path) -> np.ndarray:
             "-ac", "1", "-ar", str(SR), "-f", "s16le", "-",
         ],
         capture_output=True,
+        check=False,
     )
     if proc.returncode != 0:
         raise ProbeError(
@@ -300,7 +302,7 @@ def _write_real_negatives(
     held = real_holdout_files()
     written = 0
     file_index = 0
-    n_samples = int(round(EXTRACT_SECONDS * SR))
+    n_samples = round(EXTRACT_SECONDS * SR)
     while written < count:
         if file_index >= len(held):
             raise ProbeError(
@@ -311,7 +313,7 @@ def _write_real_negatives(
         available = int(max(0.0, (file_seconds - offset_start) / EXTRACT_SECONDS))
         take = min(count - written, available)
         for k in range(take):
-            start = int(round((offset_start + k * EXTRACT_SECONDS) * SR))
+            start = round((offset_start + k * EXTRACT_SECONDS) * SR)
             seg = raw[start : start + n_samples].astype(np.float32) / 32768.0
             if seg.size < n_samples:
                 seg = np.pad(seg, (0, n_samples - seg.size))
@@ -376,6 +378,7 @@ def engine_binary() -> Path:
             env=_cargo_env(),
             capture_output=True,
             text=True,
+            check=False,
         )
         if proc.returncode != 0:
             raise ProbeError(f"cargo build a échoué :\n{proc.stderr[-3000:]}")
@@ -389,6 +392,7 @@ def run_engine(binary: Path, *args: object, check: bool = True) -> subprocess.Co
         [str(binary), *[str(a) for a in args]],
         capture_output=True,
         text=True,
+        check=False,
     )
     if check and proc.returncode != 0:
         raise ProbeError(f"antenly {' '.join(str(a) for a in args)} rc={proc.returncode}\n"
@@ -447,8 +451,8 @@ def write_wav(path: Path, pcm: np.ndarray, sr: int = SR) -> Path:
 
 
 def slice_s(pcm: np.ndarray, start_s: float, dur_s: float) -> np.ndarray:
-    start = int(round(start_s * SR))
-    end = start + int(round(dur_s * SR))
+    start = round(start_s * SR)
+    end = start + round(dur_s * SR)
     return pcm[start:end]
 
 
@@ -483,7 +487,7 @@ def _pitch_shift_resample(pcm: np.ndarray, ratio: float) -> np.ndarray:
     proc = subprocess.run(
         [_ffmpeg(), "-v", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
          "-af", filt, "-f", "s16le", "-ac", "1", "-ar", str(SR), "-"],
-        input=data, capture_output=True,
+        input=data, capture_output=True, check=False,
     )
     if proc.returncode != 0:
         raise ProbeError(
@@ -509,7 +513,7 @@ def _speed_var(seg: np.ndarray, percent: float) -> np.ndarray:
     """Play the extract faster/slower by ``percent`` without changing its length."""
     n = seg.size
     factor = 1.0 + percent
-    new_len = int(round(n / factor))
+    new_len = round(n / factor)
     src = np.arange(new_len, dtype=np.float64) * factor
     y = np.interp(src, np.arange(n), seg.astype(np.float64)).astype(np.float32)
     if y.size < n:
@@ -992,7 +996,7 @@ def probe_density_stability(args: argparse.Namespace, binary: Path, wd: Path) ->
     plateau = [
         p for p in eligible if p["stability_recall_pct"] >= best_recall - 1.0
     ]
-    chosen = sorted(plateau, key=lambda p: (p["entries"], p["peak_cap"]))[0]
+    chosen = min(plateau, key=lambda p: (p["entries"], p["peak_cap"]))
     active = int(cfg["peak_cap_per_frame"])
     retained = chosen["peak_cap"]
     heaviest = max(curve, key=lambda p: (p["entries"], p["peak_cap"]))
@@ -1105,7 +1109,7 @@ def clopper_pearson_upper(k: int, n: int, alpha: float = 0.05) -> float:
 def parse_percent_spec(text: str) -> list[float]:
     """'+5pct' -> [5.0]; '+-5pct' -> [-5.0, 5.0]; '5' -> [5.0]."""
     raw = text.strip().lower().removesuffix("pct").strip()
-    if raw.startswith("+-") or raw.startswith("-+"):
+    if raw.startswith(("+-", "-+")):
         v = float(raw[2:])
         return [-v, v]
     return [float(raw)]
@@ -1400,7 +1404,7 @@ def _fpr_real_file_task(
     held = real_holdout_files()
     path = root / held[file_index]
     raw = _decode_opus_full_int16(path)
-    n_samples = int(round(EXTRACT_SECONDS * SR))
+    n_samples = round(EXTRACT_SECONDS * SR)
     chunk_dir = wd / f"noncatalog-real-{file_index:03d}"
     report_path = wd / f"report-noncatalog-real-{file_index:03d}.jsonl"
     journal = wd / f"journal-noncatalog-real-{file_index:03d}.jsonl"
@@ -1415,7 +1419,7 @@ def _fpr_real_file_task(
             f"{available} extraits disponibles, {count} demandes"
         )
     for k in range(count):
-        start = int(round((offset_start + k * EXTRACT_SECONDS) * SR))
+        start = round((offset_start + k * EXTRACT_SECONDS) * SR)
         seg = raw[start : start + n_samples].astype(np.float32) / 32768.0
         if seg.size < n_samples:
             seg = np.pad(seg, (0, n_samples - seg.size))
@@ -1567,7 +1571,7 @@ def probe_fpr(args: argparse.Namespace, binary: Path, wd: Path) -> int:
 def probe_sweep_threshold(args: argparse.Namespace, binary: Path, wd: Path) -> int:
     """Sweep the score threshold over our own labelled bench, publish PR curve."""
     cfg = engine_config(binary)
-    index = ensure_catalog(wd, binary)
+    ensure_catalog(wd, binary)
     n_pairs = args.limit or 1000
     qdir = wd / "known-clean"
     if not (qdir / ".count").exists():
@@ -1581,7 +1585,6 @@ def probe_sweep_threshold(args: argparse.Namespace, binary: Path, wd: Path) -> i
     pairs = wd / "sweep-pairs.tsv"
     lines: list[str] = []
     expected_ids: list[str] = []
-    positives: list[Path] = []
     for qfile in sorted(qdir.glob("ref-*.wav"))[:n_pairs]:
         ref_id = qfile.stem.split("__")[0]
         lines.append(f"{catalog / (ref_id + '.wav')}\t{qfile}")
@@ -1606,7 +1609,7 @@ def probe_sweep_threshold(args: argparse.Namespace, binary: Path, wd: Path) -> i
     scored = json.loads(proc.stdout.strip().splitlines()[-1])["scores"]
     pos_scores = scored[: len(lines) - n_pairs]
     neg_scores = scored[len(lines) - n_pairs :]
-    candidates = sorted(set([0.0, *pos_scores, *neg_scores]))
+    candidates = sorted({0.0, *pos_scores, *neg_scores})
     curve = []
     chosen = 0.0
     chosen_recall = 0.0
@@ -1616,12 +1619,13 @@ def probe_sweep_threshold(args: argparse.Namespace, binary: Path, wd: Path) -> i
         fp = sum(1 for s in neg_scores if s >= t)
         recall = tp / len(pos_scores) if pos_scores else 0.0
         precision = tp / (tp + fp) if (tp + fp) else 1.0
-        if recall >= 0.97:
-            # highest threshold that still keeps target recall -> best precision
-            if recall > chosen_recall or (recall == chosen_recall and precision >= chosen_precision):
-                chosen = t
-                chosen_recall = recall
-                chosen_precision = precision
+        # highest threshold that still keeps target recall -> best precision
+        if recall >= 0.97 and (
+            recall > chosen_recall or (recall == chosen_recall and precision >= chosen_precision)
+        ):
+            chosen = t
+            chosen_recall = recall
+            chosen_precision = precision
         curve.append({"threshold": round(float(t), 6),
                       "recall": round(recall, 6), "precision": round(precision, 6)})
     # thin the curve to a readable set while keeping the chosen point
diff --git a/api/src/antenly_api/licenses.py b/api/src/antenly_api/licenses.py
index f276308..390941b 100644
--- a/api/src/antenly_api/licenses.py
+++ b/api/src/antenly_api/licenses.py
@@ -60,6 +60,7 @@ def workspace_deps(root: Path) -> dict[str, str | None]:
         [cargo, "metadata", "--format-version", "1", "--manifest-path", str(engine / "Cargo.toml")],
         capture_output=True,
         text=True,
+        check=False,
     )
     if proc.returncode != 0:
         return deps
diff --git a/docs/fingerprint-density-stability.md b/docs/fingerprint-density-stability.md
index 4b29005..93e6f19 100644
--- a/docs/fingerprint-density-stability.md
+++ b/docs/fingerprint-density-stability.md
@@ -5,6 +5,10 @@ Mesure reproductible par le probe maison sur le banc radio réel
 références, 2 500,18 s de catalogue, 500 extraits propres de 1,8 s, 500
 extraits à 10 dB SNR, 200 extraits hors catalogue). Aucun chiffre n'est estimé.
 
+Chiffres mesurés sur `f4eafe8` (lifeos-ci 51481436233). Ils
+remplacent la mesure précédente (14,5 Mo/h), faite avant le format d'index
+actuel `ANTLIDX2` : l'index pèse 29,0 Mo/h.
+
 Commande :
 
 ```sh
@@ -13,18 +17,18 @@ ANTENLY_CORPUS_AUDIO="$CORPUS_DIR" uv run python -m antenly_api.eval.fingerprint
 
 | peak_cap / trame | entrées | octets | entrées/h | octets/h | rappel propre | stabilité 10 dB | faux positifs hors catalogue |
 |---:|---:|---:|---:|---:|---:|---:|---:|
-| 4 (retenu) | 839 273 | 10 074 520 | 1 208 465,81 | 14 506 260,72 | 99,2 % | 73,8 % | 0 |
-| 6 | 864 093 | 10 372 360 | 1 244 204,03 | 14 935 119,34 | 99,2 % | 72,8 % | 0 |
-| 8 | 866 713 | 10 403 800 | 1 247 976,55 | 14 980 389,67 | 99,2 % | 72,2 % | 0 |
-| 10 | 866 887 | 10 405 889 | 1 248 227,10 | 14 983 397,61 | 99,2 % | 72,2 % | 0 |
-| 12 | 866 887 | 10 405 889 | 1 248 227,10 | 14 983 397,61 | 99,2 % | 72,2 % | 0 |
-| 16 | 866 887 | 10 405 889 | 1 248 227,10 | 14 983 397,61 | 99,2 % | 72,2 % | 0 |
+| 4 (retenu) | 839 273 | 20 163 120 | 1 208 465,81 | 29 032 795,18 | 99,0 % | 73,2 % | 0 |
+| 6 | 864 093 | 20 708 064 | 1 244 204,03 | 29 817 457,85 | 99,0 % | 72,2 % | 0 |
+| 8 | 866 713 | 20 765 984 | 1 247 976,55 | 29 900 856,62 | 99,0 % | 71,6 % | 0 |
+| 10 | 866 887 | 20 769 872 | 1 248 227,10 | 29 906 454,94 | 99,0 % | 71,6 % | 0 |
+| 12 | 866 887 | 20 769 872 | 1 248 227,10 | 29 906 454,94 | 99,0 % | 71,6 % | 0 |
+| 16 | 866 887 | 20 769 872 | 1 248 227,10 | 29 906 454,94 | 99,0 % | 71,6 % | 0 |
 
 Arbitrage écrit : la densité sature dès `peak_cap = 10` (le plafond de pics par
 trame ne mord plus au-delà). Le point retenu est `peak_cap = 4`, qui donne la
-stabilité 10 dB la plus haute mesurée (73,8 % contre 72,2 % aux densités
-saturées) pour le plus petit index (1 208 465,81 entrées/h, 14 506 260,72
-octets/h, soit environ 3,2 % de moins que les densités saturées). Aucun gain
+stabilité 10 dB la plus haute mesurée (73,2 % contre 71,6 % aux densités
+saturées) pour le plus petit index (1 208 465,81 entrées/h, 29 032 795,18
+octets/h, soit environ 2,9 % de moins que les densités saturées). Aucun gain
 de densité n'est présenté comme gratuit : au-delà de 4, chaque point de densité
 supplémentaire coûte des entrées et des octets d'index sans gain de stabilité
-mesuré, et la stabilité décroît jusqu'à 72,2 %.
+mesuré, et la stabilité décroît jusqu'à 71,6 %.
diff --git a/engine/crates/antenly-cli/src/main.rs b/engine/crates/antenly-cli/src/main.rs
index 4999c16..a60e6e8 100644
--- a/engine/crates/antenly-cli/src/main.rs
+++ b/engine/crates/antenly-cli/src/main.rs
@@ -15,6 +15,7 @@ use antenly_core::audio::{
 use antenly_core::config::{
     active_config, configs, probe_config, ExtractionConfig, ACTIVE_CONFIG_VERSION,
 };
+use antenly_core::cqt::{match_cqt, match_union};
 use antenly_core::extract::{fingerprint_parallel, Extractor, Pcm, Plan};
 use antenly_core::fingerprint::{
     fingerprint, fingerprint_from_stft, fingerprint_windows, stft, Fingerprint, Stft,
@@ -23,7 +24,6 @@ use antenly_core::format::check_query_range;
 use antenly_core::index::{IndexAccess, InvertedIndex, MappedIndex, Origin, RefEntry};
 use antenly_core::journal::{append, JournalEntry};
 use antenly_core::json::{escape, opt_string};
-use antenly_core::cqt::{match_cqt, match_union};
 use antenly_core::matching::{match_query, match_query_robust};
 use std::io::{BufRead, Read, Write};
 use std::sync::atomic::{AtomicUsize, Ordering};
@@ -92,17 +92,26 @@ fn parse_args() -> Result<Args, String> {
             "--engine" => a.engine = Some(next(&mut it, &arg)?),
             "--fanout" => {
                 let v = next(&mut it, &arg)?;
-                a.fanout = Some(v.parse::<usize>().map_err(|_| "invalid --fanout".to_string())?);
+                a.fanout = Some(
+                    v.parse::<usize>()
+                        .map_err(|_| "invalid --fanout".to_string())?,
+                );
             }
             "--peak-cap" => {
                 let v = next(&mut it, &arg)?;
-                a.peak_cap = Some(v.parse::<usize>().map_err(|_| "invalid --peak-cap".to_string())?);
+                a.peak_cap = Some(
+                    v.parse::<usize>()
+                        .map_err(|_| "invalid --peak-cap".to_string())?,
+                );
             }
             // The index no longer holds CQT windows: accepted, nothing to skip.
             "--skip-cqt" => {}
             "--window-s" => {
                 let v = next(&mut it, &arg)?;
-                a.window_s = Some(v.parse::<f64>().map_err(|_| "invalid --window-s".to_string())?);
+                a.window_s = Some(
+                    v.parse::<f64>()
+                        .map_err(|_| "invalid --window-s".to_string())?,
+                );
             }
             other if other.starts_with("--engine=") => {
                 a.engine = Some(other["--engine=".len()..].to_string())
@@ -508,7 +517,9 @@ fn cmd_serve(
     cfg: &ExtractionConfig,
 ) -> Result<(), String> {
     if engine != "landmark" {
-        return Err(format!("--serve supports --engine landmark only, got {engine}"));
+        return Err(format!(
+            "--serve supports --engine landmark only, got {engine}"
+        ));
     }
     let index_data = MappedIndex::open(Path::new(index)).map_err(|e| format!("{index}: {e}"))?;
     let journal_path = journal
@@ -631,7 +642,11 @@ fn cmd_index_info(index: &str) -> Result<(), String> {
     let idx = MappedIndex::open(Path::new(index)).map_err(|e| format!("{index}: {e}"))?;
     let (mut catalog, mut internal) = (0usize, 0usize);
     for i in 0..idx.ref_count() as u32 {
-        match idx.ref_meta(i).map_err(|e| format!("{index}: {}", e.message()))?.1 {
+        match idx
+            .ref_meta(i)
+            .map_err(|e| format!("{index}: {}", e.message()))?
+            .1
+        {
             Origin::Catalog => catalog += 1,
             Origin::Internal => internal += 1,
         }
@@ -674,7 +689,11 @@ fn main() -> ExitCode {
     }
     if args.configs {
         let body: Vec<String> = configs().iter().map(config_json).collect();
-        println!("{{\"count\":{},\"configs\":[{}]}}", body.len(), body.join(","));
+        println!(
+            "{{\"count\":{},\"configs\":[{}]}}",
+            body.len(),
+            body.join(",")
+        );
         return ExitCode::SUCCESS;
     }
     if args.config {
@@ -813,4 +832,3 @@ fn main() -> ExitCode {
         }
     }
 }
-
diff --git a/engine/crates/antenly-core/src/audio.rs b/engine/crates/antenly-core/src/audio.rs
index e90e736..003d42a 100644
--- a/engine/crates/antenly-core/src/audio.rs
+++ b/engine/crates/antenly-core/src/audio.rs
@@ -89,10 +89,14 @@ pub fn wav_samples_mono_8k(bytes: &[u8]) -> Result<WavSamples<'_>, AudioError> {
     }
     let (format, channels, rate, bits) = fmt.ok_or(AudioError::NotWav)?;
     if channels != 1 {
-        return Err(AudioError::Unsupported(format!("{channels} channels, mono required")));
+        return Err(AudioError::Unsupported(format!(
+            "{channels} channels, mono required"
+        )));
     }
     if rate != 8_000 {
-        return Err(AudioError::Unsupported(format!("{rate} Hz, 8000 Hz required")));
+        return Err(AudioError::Unsupported(format!(
+            "{rate} Hz, 8000 Hz required"
+        )));
     }
     let data = data.ok_or(AudioError::NotWav)?;
     let samples = match (format, bits) {
@@ -224,13 +228,19 @@ mod tests {
     fn refuses_stereo() {
         let mut b = wav_header(2, 8_000, 16, 4);
         b.extend_from_slice(&[0, 0, 0, 0]);
-        assert!(matches!(parse_wav_mono_8k(&b), Err(AudioError::Unsupported(_))));
+        assert!(matches!(
+            parse_wav_mono_8k(&b),
+            Err(AudioError::Unsupported(_))
+        ));
     }
 
     #[test]
     fn refuses_wrong_rate() {
         let mut b = wav_header(1, 44_100, 16, 4);
         b.extend_from_slice(&[0, 0, 0, 0]);
-        assert!(matches!(parse_wav_mono_8k(&b), Err(AudioError::Unsupported(_))));
+        assert!(matches!(
+            parse_wav_mono_8k(&b),
+            Err(AudioError::Unsupported(_))
+        ));
     }
 }
diff --git a/engine/crates/antenly-core/src/config.rs b/engine/crates/antenly-core/src/config.rs
index f1c0b77..22f6b5c 100644
--- a/engine/crates/antenly-core/src/config.rs
+++ b/engine/crates/antenly-core/src/config.rs
@@ -114,9 +114,7 @@ pub fn probe_config(fanout: Option<usize>, peak_cap: Option<usize>) -> Extractio
     let p = peak_cap.unwrap_or(cfg.peak_cap_per_frame);
     cfg.fanout = f;
     cfg.peak_cap_per_frame = p;
-    cfg.version = Box::leak(
-        format!("{ACTIVE_CONFIG_VERSION}-probe-f{f}-p{p}").into_boxed_str(),
-    );
+    cfg.version = Box::leak(format!("{ACTIVE_CONFIG_VERSION}-probe-f{f}-p{p}").into_boxed_str());
     cfg
 }
 
diff --git a/engine/crates/antenly-core/src/cqt.rs b/engine/crates/antenly-core/src/cqt.rs
index 1b443bc..304f59c 100644
--- a/engine/crates/antenly-core/src/cqt.rs
+++ b/engine/crates/antenly-core/src/cqt.rs
@@ -9,9 +9,9 @@
 use std::collections::HashMap;
 
 use crate::config::ExtractionConfig;
+use crate::fingerprint::{Fingerprint, Stft};
 use crate::index::{CqtWindowProfile, RefEntry};
 use crate::matching::MatchResult;
-use crate::fingerprint::{Fingerprint, Stft};
 
 pub const COARSE_BANDS: usize = 96;
 pub const FINE_BANDS: usize = 224;
@@ -35,9 +35,7 @@ struct BandProj {
 impl BandProj {
     fn new(bands: usize, sr: f64, nfft: usize) -> Self {
         let nbins = nfft / 2 + 1;
-        let freq: Vec<f64> = (0..nbins)
-            .map(|b| b as f64 * sr / nfft as f64)
-            .collect();
+        let freq: Vec<f64> = (0..nbins).map(|b| b as f64 * sr / nfft as f64).collect();
         let log_lo = 40.0f64.ln();
         let log_hi = 4000.0f64.ln();
         let mut fc = Vec::with_capacity(bands);
@@ -48,8 +46,8 @@ impl BandProj {
             let center = (e0 * e1).sqrt();
             fc.push(center);
             let mut w: Vec<(usize, f64)> = Vec::new();
-            for k in 0..nbins {
-                if freq[k] >= e0 && freq[k] < e1 {
+            for (k, &f) in freq.iter().enumerate() {
+                if f >= e0 && f < e1 {
                     w.push((k, 1.0));
                 }
             }
@@ -98,9 +96,9 @@ pub fn average_power(stft: &Stft) -> Vec<f64> {
     }
     let frames = stft.frames as usize;
     for f in 0..frames {
-        for b in 0..stft.n_bins {
-            let m = stft.mags[f * stft.n_bins + b];
-            avg[b] += m * m;
+        let row = &stft.mags[f * stft.n_bins..(f + 1) * stft.n_bins];
+        for (a, &m) in avg.iter_mut().zip(row) {
+            *a += m * m;
         }
     }
     let inv = 1.0 / frames as f64;
@@ -263,20 +261,13 @@ fn pick_peaks_from_sqrt(x: &[f64]) -> Vec<(f64, usize)> {
         if v <= th {
             continue;
         }
-        let mut is_max = true;
-        for bb in b.saturating_sub(2).max(0)..=(b + 2).min(n - 1) {
-            if bb != b && x[bb] > v {
-                is_max = false;
-                break;
-            }
-        }
-        if is_max {
+        let around = &x[b.saturating_sub(2)..=(b + 2).min(n - 1)];
+        // The peak itself is never greater than itself.
+        if !around.iter().any(|&other| other > v) {
             peaks.push((v, b));
         }
     }
-    peaks.sort_by(|a, b| {
-        b.0.total_cmp(&a.0).then_with(|| a.1.cmp(&b.1))
-    });
+    peaks.sort_by(|a, b| b.0.total_cmp(&a.0).then_with(|| a.1.cmp(&b.1)));
     peaks.truncate(CQT_PEAK_CAP);
     peaks
 }
@@ -420,7 +411,7 @@ impl CqtIndex {
             fine: Vec::with_capacity(total * FINE_BANDS),
             postings: HashMap::new(),
         };
-        for (wi, ((ri, w), prep)) in flat.iter().zip(preps.into_iter()).enumerate() {
+        for (wi, ((ri, w), prep)) in flat.iter().zip(preps).enumerate() {
             let prep = prep.expect("parallel CQT preparation fills every window");
             idx.ref_idx.push(*ri as u32);
             idx.start_frame.push(w.start_frame);
diff --git a/engine/crates/antenly-core/src/extract.rs b/engine/crates/antenly-core/src/extract.rs
index 040586a..31b1cec 100644
--- a/engine/crates/antenly-core/src/extract.rs
+++ b/engine/crates/antenly-core/src/extract.rs
@@ -354,8 +354,8 @@ impl Plan {
                 && cfg.peak_neighborhood_bins >= 1
                 && 2 * cfg.peak_neighborhood_bins + 1 < DELAY
                 && m >= 4
-                && cfg.hop % W == 0
-                && n % W == 0
+                && cfg.hop.is_multiple_of(W)
+                && n.is_multiple_of(W)
                 && cfg.hop <= n
                 && n <= W * cfg.hop,
         }
@@ -1053,7 +1053,8 @@ mod tests {
                 x ^= x << 17;
                 let r = (x >> 40) as f64 / (1u64 << 24) as f64 - 0.5;
                 let t = i as f64 / 8000.0;
-                let tone = (6.283 * (300.0 + 900.0 * (t * 0.7).sin().abs()) * t).sin();
+                let tone =
+                    (std::f64::consts::TAU * (300.0 + 900.0 * (t * 0.7).sin().abs()) * t).sin();
                 (amp * (0.6 * r + 0.4 * tone) * 32_767.0) as i16
             })
             .collect()
diff --git a/engine/crates/antenly-core/src/fft.rs b/engine/crates/antenly-core/src/fft.rs
index e9399fc..256cc62 100644
--- a/engine/crates/antenly-core/src/fft.rs
+++ b/engine/crates/antenly-core/src/fft.rs
@@ -436,10 +436,7 @@ impl Fft {
                 _mm256_add_pd(ei, _mm256_mul_pd(wr, oi)),
                 _mm256_mul_pd(wi, or),
             );
-            let mag = _mm256_sqrt_pd(_mm256_add_pd(
-                _mm256_mul_pd(xr, xr),
-                _mm256_mul_pd(xi, xi),
-            ));
+            let mag = _mm256_sqrt_pd(_mm256_add_pd(_mm256_mul_pd(xr, xr), _mm256_mul_pd(xi, xi)));
             _mm256_storeu_pd(out.as_mut_ptr().add(k), mag);
             k += 4;
         }
@@ -486,8 +483,8 @@ mod tests {
         let mut im = vec![0.0; 8];
         re[0] = 1.0;
         fft.forward(&mut re, &mut im);
-        for k in 0..8 {
-            assert!((re[k] - 1.0).abs() < 1e-9);
+        for value in &re {
+            assert!((value - 1.0).abs() < 1e-9);
         }
     }
 
@@ -513,7 +510,12 @@ mod tests {
         fft.real_magnitudes(&input, &window, &mut out, &mut rr, &mut ri);
         for k in 0..=n / 2 {
             let expected = (re[k] * re[k] + im[k] * im[k]).sqrt();
-            assert!((out[k] - expected).abs() < 1e-9, "bin {k}: {} vs {}", out[k], expected);
+            assert!(
+                (out[k] - expected).abs() < 1e-9,
+                "bin {k}: {} vs {}",
+                out[k],
+                expected
+            );
         }
     }
 
diff --git a/engine/crates/antenly-core/src/fingerprint.rs b/engine/crates/antenly-core/src/fingerprint.rs
index 9ef058f..4032f3a 100644
--- a/engine/crates/antenly-core/src/fingerprint.rs
+++ b/engine/crates/antenly-core/src/fingerprint.rs
@@ -292,11 +292,7 @@ pub fn fingerprint(pcm: &[f64], cfg: &ExtractionConfig) -> Fingerprint {
 
 /// Split a signal into non-overlapping windows of `window_s` seconds and
 /// fingerprint each one. Used by the determinism probe (1 000 windows).
-pub fn fingerprint_windows(
-    pcm: &[f64],
-    cfg: &ExtractionConfig,
-    window_s: f64,
-) -> Vec<Fingerprint> {
+pub fn fingerprint_windows(pcm: &[f64], cfg: &ExtractionConfig, window_s: f64) -> Vec<Fingerprint> {
     let step = (window_s * cfg.sample_rate as f64).round() as usize;
     if step == 0 {
         return Vec::new();
@@ -350,14 +346,8 @@ fn frame_peaks(
         // beat this candidate, and comparing values is enough.
         let lo = bin.saturating_sub(nb_b).max(bin_lo);
         let hi = (bin + nb_b).min(bin_hi);
-        let mut is_max = true;
-        for b in lo..=hi {
-            if b != bin && slice[b] > m {
-                is_max = false;
-                break;
-            }
-        }
-        if !is_max {
+        // The candidate itself is never greater than itself.
+        if slice[lo..=hi].iter().any(|&other| other > m) {
             continue;
         }
         // Local maximum in time at the same bin.
@@ -507,6 +497,9 @@ mod tests {
         let pcm = tone(2.0, 700.0);
         let spec = stft(&pcm, &ACTIVE);
         let warped = warp_stft(&spec, 1.0, 1.0);
-        assert_eq!(fingerprint_from_stft(&spec, &ACTIVE), fingerprint_from_stft(&warped, &ACTIVE));
+        assert_eq!(
+            fingerprint_from_stft(&spec, &ACTIVE),
+            fingerprint_from_stft(&warped, &ACTIVE)
+        );
     }
 }
diff --git a/engine/crates/antenly-core/src/lib.rs b/engine/crates/antenly-core/src/lib.rs
index 30a23b0..49512d2 100644
--- a/engine/crates/antenly-core/src/lib.rs
+++ b/engine/crates/antenly-core/src/lib.rs
@@ -9,6 +9,8 @@
 
 pub mod audio;
 pub mod config;
+// Prototype of the second engine, postponed to phase 2 (ISC-12).
+#[allow(dead_code)]
 pub mod cqt;
 pub mod extract;
 pub mod fft;
diff --git a/engine/crates/antenly-core/src/votes.rs b/engine/crates/antenly-core/src/votes.rs
index e575b64..1151f23 100644
--- a/engine/crates/antenly-core/src/votes.rs
+++ b/engine/crates/antenly-core/src/votes.rs
@@ -227,7 +227,7 @@ impl Sieve {
         let query = lists.iter().map(|l| l.anchor).max().unwrap_or(0);
         let lowest = layout.slot(0, 0u32.wrapping_sub(query));
         // Slices of a reference, from the lowest delta to the highest.
-        let width = (u64::from(furthest) + u64::from(query) >> layout.slice) + 1;
+        let width = ((u64::from(furthest) + u64::from(query)) >> layout.slice) + 1;
         let (stride, size) = (u64::from(layout.stride), u64::from(layout.mask) + 1);
         let end = u64::from(ref_count) * stride + width;
         self.concerned.clear();
#PATCH-FIN#
