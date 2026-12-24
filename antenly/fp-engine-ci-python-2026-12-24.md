# CI Python : ruff et import cassé des tests d'ingestion (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `b4bb9182ea41c90dc3775f5c40926d8e934651fa`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie ni le script ni le correctif à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "543a93990aa1dbcbacafcf499d2a397ac5fbba044b4cd28da5276256202bcdb3  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : toucher engine/, l'ISA ou le carry, modifier un autre fichier, lancer un build, un test ou une revue, réécrire l'historique,
pousser, merger, afficher un secret. Si la commande s'arrête, ne corrige rien et ne contourne rien : écris
`{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris
`{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=b4bb9182ea41c90dc3775f5c40926d8e934651fa
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
P=$(mktemp); awk '/^#PATCH-DEBUT#$/{f=1;next}/^#PATCH-FIN#$/{f=0}f' "$PROMPT" > "$P"
[ "$(sha256sum "$P" | cut -c1-64)" = d1fa254cff4194c725932003c674412c2626ab67592a322639288b0c58f89170 ] || stop "correctif altéré"
git apply --check "$P" || stop "correctif inapplicable"
git apply "$P"
[ -z "$(git diff --name-only | grep -vE '^api/tests/ingest/')" ] || stop "fichier inattendu"
moi() { git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "$1"; }
git add api/tests/ingest/test_no_spectral_denoise.py; moi "test(ingest): contrôle anti-débruitage rebranché sur fprint, tout le moteur Rust inspecté"
git add api/tests/ingest; moi "style(api): ruff sur les tests d'ingestion"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre à la fin"
[ -z "$(git diff --name-only "$BASE" HEAD -- MEMORY engine)" ] || stop "ISA ou moteur touché"
git log --oneline --stat "$BASE"..HEAD
echo "ARBRE $(git rev-parse HEAD^{tree})"
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#

## Correctif (extrait automatiquement)

#PATCH-DEBUT#
diff --git a/api/tests/ingest/test_cadence_validation.py b/api/tests/ingest/test_cadence_validation.py
index 024c8bc1..47b5eab0 100644
--- a/api/tests/ingest/test_cadence_validation.py
+++ b/api/tests/ingest/test_cadence_validation.py
@@ -65,7 +65,7 @@ def client() -> TestClient:
     return test_client
 
 
-def _channel_body(**cadence: float | int) -> dict[str, object]:
+def _channel_body(**cadence: float) -> dict[str, object]:
     body: dict[str, object] = {"name": "Radio test", "type": "radio", "country": "SN"}
     body.update(cadence)
     return body
diff --git a/api/tests/ingest/test_ingest_scripts.py b/api/tests/ingest/test_ingest_scripts.py
index 5f2bd6af..28bff0ab 100644
--- a/api/tests/ingest/test_ingest_scripts.py
+++ b/api/tests/ingest/test_ingest_scripts.py
@@ -12,6 +12,7 @@ import subprocess
 import sys
 from datetime import UTC, datetime, timedelta
 from pathlib import Path
+from typing import Self
 
 ROOT = Path(__file__).resolve().parents[3]
 INGEST = ROOT / "scripts" / "ingest"
@@ -1386,10 +1387,10 @@ def test_audit_gaps_reprise_lente_echec(tmp_path: Path) -> None:
     t0 = datetime(2026, 11, 25, tzinfo=UTC)
     # segment 0..60 ; trou source 60..660 ; source revient a 661 ;
     # capture ne reprend qu'a 1061 (>300 s apres retour) .
-    records = _segments("station-a", "http", t0, 1)
-    records += _segments("station-a", "http", t0 + timedelta(seconds=1061), 1)
     gap_from = t0 + timedelta(seconds=60)
     gap_to = t0 + timedelta(seconds=1061)
+    records = _segments("station-a", "http", t0, 1)
+    records += _segments("station-a", "http", gap_to, 1)
     # Pour classer source : injoignable de gap_from a gap_to inclus.
     # Mais si gap_to = debut du segment suivant, mettre la derniere
     # injoignable juste avant, et le retour juste apres une borne
@@ -1539,7 +1540,7 @@ def test_source_probe_ecrit_latence_et_latence_ms_egales(tmp_path: Path, monkeyp
         def read(self, _n: int = -1) -> bytes:
             return b"\0" * 16
 
-        def __enter__(self) -> _FakeResponse:
+        def __enter__(self) -> Self:
             return self
 
         def __exit__(self, *_exc) -> bool:
@@ -1589,7 +1590,7 @@ class _StreamResponse:
             raise AssertionError("lecture non bornée du flux entier")
         return b"\0" * n
 
-    def __enter__(self) -> _StreamResponse:
+    def __enter__(self) -> Self:
         return self
 
     def __exit__(self, *_exc) -> bool:
diff --git a/api/tests/ingest/test_no_spectral_denoise.py b/api/tests/ingest/test_no_spectral_denoise.py
index 8af20d9d..4d3d9e42 100644
--- a/api/tests/ingest/test_no_spectral_denoise.py
+++ b/api/tests/ingest/test_no_spectral_denoise.py
@@ -31,18 +31,20 @@ CORPUS = ROOT / "scripts" / "corpus"
 if str(CORPUS) not in sys.path:
     sys.path.append(str(CORPUS))
 
-from preannot import fp
+from preannot import fprint
 
-# Maillons disponibles de la chaîne tap -> décodage -> empreinte. Le moteur Rust
-# est encore un stub ; il est inspecté quand même pour qu'un étage de débruitage
-# ajouté plus tard fasse échouer la preuve.
+# Maillons de la chaîne tap -> décodage -> empreinte. Tous les fichiers sources du
+# moteur Rust sont inspectés, pas seulement ses points d'entrée : le décodage et
+# l'extraction de production y vivent.
+ENGINE_FILES = tuple(sorted((ROOT / "engine" / "crates").glob("*/src/**/*.rs")))
 CHAIN_FILES = (
     ROOT / "tools" / "inventory" / "capture.py",
     ROOT / "tools" / "inventory" / "probe.py",
     ROOT / "scripts" / "capture.sh",
-    ROOT / "scripts" / "corpus" / "preannot" / "fp.py",
+    ROOT / "scripts" / "corpus" / "preannot" / "fprint.py",
     ROOT / "engine" / "crates" / "antenly-core" / "src" / "lib.rs",
     ROOT / "engine" / "crates" / "antenly-cli" / "src" / "main.rs",
+    *ENGINE_FILES,
 )
 
 # Filtres et API de réduction de bruit spectrale connus (FFmpeg et bibliothèques).
@@ -90,7 +92,7 @@ def test_commandes_ffmpeg_de_la_chaine_sans_filtre_audio() -> None:
 
 
 def test_extraction_sans_debruitage_dans_son_code() -> None:
-    for function in (fp.decode, fp.spec_peaks, fp.pairs, fp.fingerprint):
+    for function in (fprint.pcm_from_path, fprint.peaks, fprint.pairs, fprint.fingerprints):
         source = inspect.getsource(function)
         assert not DENOISE_RE.search(source), f"{function.__name__} applique un débruitage"
 
@@ -139,8 +141,8 @@ def _spectral_denoise(samples: np.ndarray, over: float = 2.0, floor: float = 0.0
 
 
 def _fingerprint(samples: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
-    times, freqs = fp.spec_peaks(samples)
-    return fp.pairs(times, freqs)
+    times, freqs, _frames = fprint.peaks(samples)
+    return fprint.pairs(times, freqs)
 
 
 def _recognized(
diff --git a/api/tests/ingest/test_soak_run.py b/api/tests/ingest/test_soak_run.py
index efa0c854..1b1e40ef 100644
--- a/api/tests/ingest/test_soak_run.py
+++ b/api/tests/ingest/test_soak_run.py
@@ -21,7 +21,7 @@ BASE_CSV = ROOT / "data" / "ingest" / "channels-10.csv"
 sys.path.insert(0, str(ROOT / "scripts" / "ingest" / "worker_v2"))
 sys.path.insert(0, str(ROOT / "tools" / "inventory"))
 
-from channels import load_channels_csv  # noqa: E402
+from channels import load_channels_csv
 
 
 def _script() -> str:
diff --git a/api/tests/ingest/test_soak_v3_hls_cutoff.py b/api/tests/ingest/test_soak_v3_hls_cutoff.py
index a98adce6..e2588202 100644
--- a/api/tests/ingest/test_soak_v3_hls_cutoff.py
+++ b/api/tests/ingest/test_soak_v3_hls_cutoff.py
@@ -22,10 +22,10 @@ ROOT = Path(__file__).resolve().parents[3]
 sys.path.insert(0, str(ROOT / "scripts" / "ingest" / "worker_v2"))
 sys.path.insert(0, str(ROOT / "tools" / "inventory"))
 
-import capture  # noqa: E402
-import channel_loop  # noqa: E402
-from channels import ChannelSpec, WorkerConfig  # noqa: E402
-from ffmpeg_tap import (  # noqa: E402
+import capture
+import channel_loop
+from channels import ChannelSpec, WorkerConfig
+from ffmpeg_tap import (
     ContinuousSegmentCapture,
     ReadySegment,
     wav_duration_s,
diff --git a/api/tests/ingest/test_worker_v2_fast_reconnect.py b/api/tests/ingest/test_worker_v2_fast_reconnect.py
index cf99dff0..35403522 100644
--- a/api/tests/ingest/test_worker_v2_fast_reconnect.py
+++ b/api/tests/ingest/test_worker_v2_fast_reconnect.py
@@ -19,10 +19,10 @@ ROOT = Path(__file__).resolve().parents[3]
 sys.path.insert(0, str(ROOT / "scripts" / "ingest" / "worker_v2"))
 sys.path.insert(0, str(ROOT / "tools" / "inventory"))
 
-import capture  # noqa: E402
-import channel_loop  # noqa: E402
-from channels import ChannelSpec, WorkerConfig  # noqa: E402
-from ffmpeg_tap import ContinuousSegmentCapture  # noqa: E402
+import capture
+import channel_loop
+from channels import ChannelSpec, WorkerConfig
+from ffmpeg_tap import ContinuousSegmentCapture
 
 URL_HTTP = "https://radio.example.invalid/live.mp3"
 
diff --git a/api/tests/ingest/test_worker_v2_integration.py b/api/tests/ingest/test_worker_v2_integration.py
index 987b9b2c..d3f3e0de 100644
--- a/api/tests/ingest/test_worker_v2_integration.py
+++ b/api/tests/ingest/test_worker_v2_integration.py
@@ -13,7 +13,6 @@ import sys
 from pathlib import Path
 
 import pytest
-
 from worker_v2_helpers import ROOT, ffmpeg_ok, start_realtime_stream
 
 sys.path[:0] = [
@@ -83,6 +82,7 @@ def test_worker_v2_local_flux_probes_lisent(tmp_path: Path) -> None:
             text=True,
             env=env,
             timeout=60,
+            check=False,
         )
         assert audit.returncode in (0, 1), audit.stderr + audit.stdout
 
@@ -100,6 +100,7 @@ def test_worker_v2_local_flux_probes_lisent(tmp_path: Path) -> None:
             text=True,
             env=env,
             timeout=60,
+            check=False,
         )
         up_out = up.stderr + up.stdout
         assert up.returncode in (0, 1, 2), up_out
@@ -122,6 +123,7 @@ def test_worker_v2_local_flux_probes_lisent(tmp_path: Path) -> None:
             text=True,
             env=env,
             timeout=60,
+            check=False,
         )
         assert cost.returncode in (0, 1, 2), cost.stderr + cost.stdout
         assert "fichier absent" not in (cost.stderr + cost.stdout)
diff --git a/api/tests/ingest/test_worker_v2_realtime.py b/api/tests/ingest/test_worker_v2_realtime.py
index b4300747..dc1c1c13 100644
--- a/api/tests/ingest/test_worker_v2_realtime.py
+++ b/api/tests/ingest/test_worker_v2_realtime.py
@@ -10,7 +10,6 @@ from datetime import datetime
 from pathlib import Path
 
 import pytest
-
 from worker_v2_helpers import ROOT, ffmpeg_ok, start_realtime_stream
 
 sys.path[:0] = [
@@ -21,7 +20,7 @@ sys.path[:0] = [
 
 
 def _parse_utc(value: str) -> datetime:
-    return datetime.fromisoformat(value.replace("Z", "+00:00"))
+    return datetime.fromisoformat(value)
 
 
 @pytest.mark.timeout(150)
@@ -163,6 +162,7 @@ def test_worker_v2_coupure_reconnexion_trou_audit(tmp_path: Path) -> None:
             text=True,
             env=env,
             timeout=60,
+            check=False,
         )
         out = audit.stderr + audit.stdout
         # Soit trou détecté (exit 1), soit couverture OK si reprise rapide —
diff --git a/api/tests/ingest/test_worker_v2_unit.py b/api/tests/ingest/test_worker_v2_unit.py
index 1fa29ded..f3217070 100644
--- a/api/tests/ingest/test_worker_v2_unit.py
+++ b/api/tests/ingest/test_worker_v2_unit.py
@@ -7,17 +7,15 @@ import resource
 from datetime import UTC, datetime
 from pathlib import Path
 
-import pytest
-
 ROOT = Path(__file__).resolve().parents[3]
 import sys
 
 sys.path.insert(0, str(ROOT / "scripts" / "ingest" / "worker_v2"))
 
-from channels import apply_resource_limits  # noqa: E402
-from ffmpeg_tap import _lift_addr_space_limit  # noqa: E402
-from runtime import ChannelSpec, load_channels_csv  # noqa: E402
-from writers import IngestWriters  # noqa: E402
+from channels import apply_resource_limits
+from ffmpeg_tap import _lift_addr_space_limit
+from runtime import ChannelSpec, load_channels_csv
+from writers import IngestWriters
 
 
 def test_writers_formats_lisible_par_probes(tmp_path: Path) -> None:
@@ -277,7 +275,7 @@ def test_supervisor_restarts_on_stall(tmp_path: Path, monkeypatch) -> None:
     spawned: list[FakeProc] = []
 
     class FakeCtx:
-        def Process(self, **kwargs):  # noqa: N802
+        def Process(self, **kwargs):
             proc = FakeProc()
             spawned.append(proc)
             return proc
diff --git a/api/tests/ingest/worker_v2_helpers.py b/api/tests/ingest/worker_v2_helpers.py
index 63a1d8db..76dfdd74 100644
--- a/api/tests/ingest/worker_v2_helpers.py
+++ b/api/tests/ingest/worker_v2_helpers.py
@@ -8,9 +8,9 @@ import struct
 import subprocess
 import threading
 import time
+from collections.abc import Callable
 from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
 from pathlib import Path
-from typing import Callable
 
 ROOT = Path(__file__).resolve().parents[3]
 
@@ -89,7 +89,7 @@ def start_local_stream(wav_bytes: bytes) -> tuple[str, Callable[[], None]]:
     """Démarre un serveur HTTP qui boucle le WAV (peut burster)."""
 
     class Handler(BaseHTTPRequestHandler):
-        def do_GET(self):  # noqa: N802
+        def do_GET(self):
             self.send_response(200)
             self.send_header("Content-Type", "audio/wav")
             self.send_header("Content-Length", str(len(wav_bytes)))
@@ -127,7 +127,7 @@ def start_realtime_stream(
     clients: list = []
 
     class Handler(BaseHTTPRequestHandler):
-        def do_GET(self):  # noqa: N802
+        def do_GET(self):
             clients.append(self)
             self.send_response(200)
             self.send_header("Content-Type", "audio/wav")
#PATCH-FIN#
