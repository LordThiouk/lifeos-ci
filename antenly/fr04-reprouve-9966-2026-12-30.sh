#!/usr/bin/env bash
set -euo pipefail
export LIFEOS="${LIFEOS:-$(realpath ../lifeos/LIFEOS/TOOLS)}"
export OUTIL="$LIFEOS/ISATool.ts"
ISA=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
PRED=data/annotation/fr04-lots/predictions-test-continu-v1.json
case "$(git rev-parse HEAD)" in 9966fe76*) ;; *) echo "tête inattendue"; exit 1;; esac
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
command -v uv >/dev/null || pip install -q uv || pip install -q --break-system-packages uv
trap 'git checkout -q -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
bun "$OUTIL" verify "$ISA"
echo "== identité avec 41930b39 (hors MEMORY et prédictions)"
git diff --stat 41930b39 HEAD -- . ':(exclude)MEMORY' ":(exclude)$PRED"
git diff --quiet 41930b39 HEAD -- . ':(exclude)MEMORY' ":(exclude)$PRED"
( cd api && uv sync --frozen -q )
curl -fsSL -o /tmp/mech.sh https://raw.githubusercontent.com/LordThiouk/lifeos-ci/4eff890339946b24f648ff5fbd18369cfce741b3/opencode/verify-mech-checks.sh

python3 - "$ISA" "$PRED" <<'PY'
import hashlib, json, os, re, subprocess, sys
isa, pred = sys.argv[1:]
ecarts = []
def attend(nom, obtenu, voulu):
    print(f"{nom}: {obtenu}")
    if obtenu != voulu:
        ecarts.append(f"{nom}: obtenu {obtenu!r}, attendu {voulu!r}")
def sh(*a, cwd="api"):
    return subprocess.run(a, cwd=cwd, capture_output=True, text=True)
def tests(nom, voulu, *chemins):
    r = sh("uv", "run", "--frozen", "pytest", "-q", *chemins)
    fin = (r.stdout.strip().split("\n") or [""])[-1]
    n = re.search(r"(\d+) passed", fin)
    attend(nom, (r.returncode, int(n[1]) if n else None, bool(re.search(r"failed|error", fin))), (0, voulu, False))
def evalue(*a):
    r = sh("uv", "run", "--frozen", "python", "-m", "antenly_api.eval.segmentation", *a)
    if not r.stdout.strip().startswith("{"):
        ecarts.append(f"évaluateur {a}: sortie illisible, rc={r.returncode}, {r.stderr[-300:]}")
        return {}
    return json.loads(r.stdout)
p = lambda x: round(100 * x, 1)

attend("empreinte prédictions", hashlib.sha256(open(pred, "rb").read()).hexdigest()[:16], "3805a5768ac9b27f")
tests("tests/segmentation", 325, "tests/segmentation")
tests("test_schema", 12, "tests/segmentation/test_schema.py")
tests("test_min_duration", 5, "tests/segmentation/test_min_duration.py")
tests("test_threshold_state", 11, "tests/segmentation/test_threshold_state.py")
tests("test_coherence", 80, "tests/segmentation/test_coherence.py")
tests("test_short_report+test_sondage", 26, "tests/segmentation/test_short_report.py", "tests/segmentation/test_sondage.py")

communs = ["--unit=airtime", "--protocole=sondage", "--manifest", "../data/annotation/fr04-lots/manifest-test-continu-v1.json", "--predictions", "../" + pred]
try:
    d = evalue("--split=test", *communs)
    s = d["split_test"]
    attend("ISC-2", [p(s["rate"]), p(s["ci95_low"]), p(s["ci95_high"]), s["n"], p(s["four_classes"]["rate"]), s["four_classes"]["n"], p(s["without_rule"]["rate"]), s["verdict"], d["stations_under_30"], d["judged"], d["guard"]["verdict"]],
           [93.2, 90.9, 95.2, 269, 90.5, 292, 92.8, "PASS", [], 300, "PASS"])
    d = evalue("--per-class", *communs)
    c = d["confusion"]
    ligne = lambda v, cl: [p(c[v][k]["share"]) for k in cl]
    attend("ISC-3 parole", ligne("parole", ["parole", "musique", "pub", "autre", "jingle"]), [95.6, 2.8, 0.7, 0.6, 0.3])
    attend("ISC-3 musique", ligne("musique", ["musique", "pub", "jingle", "parole"]) + [c["musique"]["parole"]["n"]], [90.0, 5.9, 3.3, 0.8, 1])
    attend("ISC-3 pub", ligne("pub", ["pub", "parole", "musique"]), [63.0, 27.2, 9.8])
    attend("ISC-3 jingle", ligne("jingle", ["jingle", "musique"]), [46.7, 53.3])
    attend("ISC-3 effectifs", [d["per_class"][k]["n"] for k in ("parole", "musique", "pub", "jingle")], [152, 117, 19, 4])
    d = evalue("--per-class", "--per-station", *communs)
    ps = d["per_station"]; st = ps["stations"]
    attend("ISC-11 erreurs", [p(ps["class_error"]["parole"]["error"]), p(ps["class_error"]["musique"]["error"])], [4.4, 10.0])
    attend("ISC-11 stations", {k: v["gap_verdict"] for k, v in sorted(st.items())}, {"afiafm": "PASS", "lovefm": "PASS", "rfm": "NON_JUGEABLE", "rtsmatam": "PASS", "sudfm": "PASS", "zikfm": "PASS"})
    attend("ISC-11 brutes", [p(st["afiafm"]["error_by_class"]["musique"]), p(st["lovefm"]["error_by_class"]["parole"]), round(100 * st["sudfm"]["error_by_class"]["musique"]), ps["verdict"], d["stations_under_30"]], [100.0, 100.0, 67, "NON_JUGEABLE", []])
    sp = d["short_passages"]
    attend("ISC-14", [sp["n"], p(sp["airtime_share"]), p(sp["score_before_rule"]["rate"]), p(sp["score_after_rule"]["rate"]), sp["mentions"]], [19, 5.9, 41.8, 47.4, ["durée estimée par la machine", "une seule écoute humaine"]])
except (KeyError, TypeError) as e:
    ecarts.append(f"champ absent dans une sortie d'évaluation: {e!r}")

b = evalue("--boundary-p95").get("boundary_p95", {})
attend("ISC-12", [b.get("p95_start_ms"), b.get("p95_end_ms"), b.get("verdict"), b.get("reviewed_segments")], [666.0, 0.0, "FAIL", 750])

r = sh("uv", "run", "--frozen", "python", "../scripts/check/fr04_threshold_state.py")
if r.returncode != 0:
    r = sh("python3", "scripts/check/fr04_threshold_state.py", cwd=".")
lignes = open(isa, encoding="utf-8").read().split("\n")
mention = next((i + 1 for i, l in enumerate(lignes) if "seuils déjà fixés" in l), None)
attend("ISC-9", [r.returncode, "FROZEN_ALLOWED" in r.stdout, mention], [0, True, 330])

if ecarts:
    print("ÉCARTS, rien n'est écrit :\n- " + "\n- ".join(ecarts))
    sys.exit(1)

id_court = "9966fe76"
rejoue = f" Rejoué au commit {id_court} le 2026-12-30 (tests/segmentation : 325 passed)"
identite = f"code et tests identiques à ceux du commit 41930b39 (diff vide hors MEMORY et fichier de prédictions)"
pf = f" avec {pred} (empreinte 3805a5768ac9b27f) et manifest-test-continu-v1.json : chiffres identiques."
ajout = {
    "ISC-1": rejoue + " : test_schema.py 12 passed.",
    "ISC-2": rejoue + " : évaluation rejouée" + pf + " Écoute et prédictions reprises de la mesure d'origine citée ci-dessus, non refaites ; " + identite + ".",
    "ISC-3": rejoue + " : évaluation rejouée" + pf + " Écoute et prédictions reprises de la mesure d'origine citée ci-dessus, non refaites ; " + identite + ".",
    "ISC-7": rejoue + " : test_min_duration.py 5 passed.",
    "ISC-9": rejoue + " : contrôle d'état rejoué, exit 0, FROZEN_ALLOWED ; test_threshold_state.py 11 passed.",
    "ISC-11": rejoue + " : évaluation rejouée" + pf + " Écoute et prédictions reprises de la mesure d'origine citée ci-dessus, non refaites ; " + identite + ".",
    "ISC-12": rejoue + " : --boundary-p95 rejoué, début 666 ms, fin 0 ms, FAIL, 750 segments.",
    "ISC-13": rejoue + " : test_coherence.py 80 passed. La mesure 52719917677 sur les fichiers d'entraînement est reprise, non refaite ; " + identite + ".",
    "ISC-14": rejoue + " : n=19, 5,9 %, 41,8 % et 47,4 % recalculés" + pf + " test_short_report.py et test_sondage.py 26 passed. Tirage rejoué et drapeaux : repris de la mesure d'origine, non refaits.",
}
for isc, suffixe in ajout.items():
    derniere = [l for l in lignes if l.startswith(f"- {isc}: ")][-1]
    base = re.sub(r"\s*\[@[0-9a-f]+\]\s*$", "", derniere[len(f"- {isc}: "):]).rstrip()
    if not base.endswith("."):
        base += "."
    subprocess.run(["bun", os.environ["OUTIL"], "tick", isa, "--isc", isc, "--evidence", base + suffixe], check=True)
PY

bun "$OUTIL" verify "$ISA"
grep -q '^progress: 9/9$' "$ISA"
[ "$(grep -cE '^- \[x\] A[1-4] ' "$ISA")" = 4 ]
critere() { git show "$1" | grep -E '^- \[.\] \*\*ISC|^- \[.\] A[0-9]|^\| ISC-' | sha256sum; }
[ "$(critere HEAD:$ISA)" = "$(grep -E '^- \[.\] \*\*ISC|^- \[.\] A[0-9]|^\| ISC-' "$ISA" | sha256sum)" ]
echo "== porte de signature du build"
cat > /tmp/garde.ts <<'TS'
const { buildGuard, checkedIscIds } = await import(`${process.env.LIFEOS}/FullRunBuildGuard.ts`);
const isa = `${process.cwd()}/MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md`;
const t = await Bun.file(isa).text();
const r = buildGuard(isa, t, checkedIscIds(t));
console.log(JSON.stringify(r), checkedIscIds(t).length);
process.exit(r.ok && checkedIscIds(t).length === 9 ? 0 : 1);
TS
bun /tmp/garde.ts
echo "== contrôle des preuves"
bash /tmp/mech.sh --repo "$PWD" --isa "$PWD/$ISA" --out /tmp/mech.md || true
grep -E 'Preuves|Secrets' /tmp/mech.md
grep -q 'Preuves : \*\*PASS\*\*' /tmp/mech.md
[ "$(git status --porcelain)" = " M $ISA" ]
git add "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): preuves des 9 ISC rejouées sur 9966fe76 [skip ci]"
git diff --numstat HEAD~1 HEAD
git log --oneline -1
