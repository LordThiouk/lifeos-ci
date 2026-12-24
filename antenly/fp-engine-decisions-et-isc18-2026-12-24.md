# Moteur d'empreintes : décisions Papa du 2026-12-24 (ISA) et règle de la sonde ISC-18

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `f4eafe8cc5aba62c2ec58eb70926d0ed1bdbf6a1`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie pas le script à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "40029ae1349c7772ef3c559d5fc97b66229f47cb29a49690b0fc3feb937a2349  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : cocher ou décocher une ISC, modifier un autre fichier, éditer l'ISA autrement que par ce script, lancer un build,
un test ou une revue, écrire le carry, réécrire l'historique, pousser, merger, afficher un secret. Si la commande s'arrête,
ne corrige rien et ne contourne rien : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.
Si elle finit par `SCRIPT TERMINÉ` : écris `{"status":"pass"}` puis la sortie brute dans `/tmp/task_done.md`. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=f4eafe8cc5aba62c2ec58eb70926d0ed1bdbf6a1
ISA=MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md
PROBE=api/src/antenly_api/eval/fingerprint.py
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
T="bun $OUTIL"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
trap 'git checkout -q HEAD -- "$ISA" "$PROBE"; echo "ÉCHEC, fichiers restaurés"' ERR
# 1. Contenu exact de l'ISA de f4eafe8
[ "$(sha256sum "$ISA" | cut -c1-64)" = 46a2402d4034c3729ed90004a4f0fc7ca25bb29628e65ea2d979ca607c89ff3b ]
echo "contenu de départ : identique à f4eafe8"
# 2. La clé présente est l'officielle : elle valide la dernière ISA signée par la CI
[ -s "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" ]
W=$(mktemp -d); git show "${TEMOIN:-604d2ac}:$ISA" > "$W/ISA.md"
$T verify "$W/ISA.md"; rm -rf "$W"
echo "clé officielle : confirmée sur 604d2ac"
# 3. Mises à jour de l'ISA, par ISATool seulement
$T replace "$ISA" --old "anchors_to: derived: complémentarité CQT" --new "anchors_to: derived: complémentarité CQT [scope:phase-2 — décision Papa 2026-12-24, second moteur CQT et union reportés]"
$T replace "$ISA" --old "| ISC-4 | performance | ingestion d'un mois de fenêtres puis 10 000 requêtes chronométrées |" --new "| ISC-4 | performance | ingestion d'un mois de fenêtres puis 200 requêtes chronométrées |"
$T replace "$ISA" --old "check: ingestion d'un mois de fenêtres puis 10 000 requêtes chronométrées ·" --new "check: ingestion d'un mois de fenêtres puis 200 requêtes chronométrées ·"
$T append "$ISA" --section "Decisions" --text "- 2026-12-24 (décision Papa) : ISC-12 (second moteur CQT et union) est reporté en phase 2, non construit maintenant. Le libellé d'ISC-4 passe de 10 000 à 200 requêtes, comme engine/tests/test_index_perf.py. Seuils inchangés, aucun critère coché par cette décision."
$T append "$ISA" --section "Decisions" --text "- 2026-12-24 (décision Papa) : ISC-18, 6 paires par pic retenues pour le compromis rappel / coût d'index. Mesure sur f4eafe8 (lifeos-ci 51481436233, 500 extraits à 10 dB, 200 négatifs) : 6 donne 73,2 % et 29,0 Mo/h, 16 donne 74,4 % et 67,8 Mo/h, 0 faux positif partout. L'ancienne règle (rappel maximal) retenait 16. Nouvelle règle, écrite après lecture de ces résultats : plus petit index dont le rappel est à moins d'une erreur type du meilleur (1,95 point pour 500 extraits). La marge d'un point d'ISC-19 aurait retenu 8. Aucun critère coché par cette décision."
$T verify "$ISA"
[ "$(git diff --name-only)" = "$ISA" ]
[ "$(grep -cE '^- \[x\] \*\*ISC' "$ISA")" = 18 ]
[ "$(git diff --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "7 5" ]
moi() { git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "$1"; }
git add -- "$ISA"
moi "isa(fp-engine): ISC-12 en phase 2, ISC-4 sur 200 requêtes, ISC-18 à 6 paires par pic (décisions Papa 2026-12-24)"
# 4. Règle de sélection de la sonde ISC-18
P=$(mktemp); awk '/^#PATCH-DEBUT#$/{f=1;next}/^#PATCH-FIN#$/{f=0}f' "$PROMPT" > "$P"
[ "$(sha256sum "$P" | cut -c1-64)" = a6dd5def64180b63b7557848f2cfa5969b44d1e28e093d4fdcf10ce14bb78026 ]
git apply --check "$P"; git apply "$P"; rm -f "$P"
python3 -m py_compile "$PROBE"; find api -name '__pycache__' -newer "$ISA" -prune -exec rm -rf {} + 2>/dev/null || true
[ "$(git diff --name-only)" = "$PROBE" ]
git add -- "$PROBE"
moi "eval(fp-engine): ISC-18, plus petit index à moins d'une erreur type du meilleur rappel"
trap - ERR
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre à la fin"
[ "$(git diff --name-only "$BASE" HEAD | sort | tr '\n' ' ')" = "$ISA $PROBE " ] || stop "fichiers inattendus"
git log --oneline --stat "$BASE"..HEAD
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#

## Correctif de la sonde (extrait automatiquement)

#PATCH-DEBUT#
diff --git a/api/src/antenly_api/eval/fingerprint.py b/api/src/antenly_api/eval/fingerprint.py
index 0051b81..e226b5f 100644
--- a/api/src/antenly_api/eval/fingerprint.py
+++ b/api/src/antenly_api/eval/fingerprint.py
@@ -845,6 +845,21 @@ def _per_hour(value: int, ref_seconds: float) -> float:
     return round(value * 3600.0 / ref_seconds, 2) if ref_seconds > 0 else 0.0
 
 
+def select_pairs_per_peak(curve: list[dict], queries: int) -> tuple[dict, float]:
+    """Smallest index whose recall is within one standard error of the best.
+
+    The margin is the binomial standard error of the best recall on this bench,
+    so it follows the sample size instead of being a hand-picked figure. A gain
+    smaller than the measurement noise does not justify a larger index.
+    """
+    eligible = [p for p in curve if p["background_false_positives"] == 0] or curve
+    best = max(p["recall_10db_pct"] for p in eligible)
+    margin = (best * (100.0 - best) / queries) ** 0.5 if queries > 0 else 0.0
+    plateau = [p for p in eligible if p["recall_10db_pct"] >= best - margin]
+    chosen = min(plateau, key=lambda p: (p["index_bytes"], p["fanout"]))
+    return chosen, round(margin, 2)
+
+
 def probe_sweep_pairs_per_peak(args: argparse.Namespace, binary: Path, wd: Path) -> int:
     """ISC-18: sweep pairs per peak, measure 10 dB votes, background, cost."""
     cfg = engine_config(binary)
@@ -889,13 +904,8 @@ def probe_sweep_pairs_per_peak(args: argparse.Namespace, binary: Path, wd: Path)
             }
         )
         index.unlink(missing_ok=True)
-    eligible = [p for p in curve if p["background_false_positives"] == 0]
-    if not eligible:
-        eligible = curve
-    best = sorted(
-        eligible,
-        key=lambda p: (-p["recall_10db_pct"], p["entries"], p["fanout"]),
-    )[0]
+    known_queries = len(list(known_dir.glob("*.wav")))
+    best, margin = select_pairs_per_peak(curve, known_queries)
     retained = best["fanout"]
     active = int(cfg["fanout"])
     decision = (
@@ -909,14 +919,15 @@ def probe_sweep_pairs_per_peak(args: argparse.Namespace, binary: Path, wd: Path)
         "mode": "sweep-pairs-per-peak",
         "bench": bench_label(),
         "config_version": cfg["version"],
-        "known_queries": len(list(known_dir.glob("*.wav"))),
+        "known_queries": known_queries,
         "negative_queries": len(list(neg_dir.glob("*.wav"))),
         "snr_db": 10,
         "ref_seconds": ref_seconds,
         "selection_rule": (
-            "zero faux positif hors catalogue, puis rappel 10 dB maximal, "
-            "puis plus petit cout d'index"
+            "zero faux positif hors catalogue, rappel 10 dB a moins d'une erreur "
+            "type du meilleur mesure, puis plus petit index"
         ),
+        "recall_margin_pct": margin,
         "active_fanout": active,
         "retained_fanout": retained,
         "retained_matches_active": retained == active,
#PATCH-FIN#
