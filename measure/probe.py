"""Rejoue des sondes du dépôt cible et ne garde que des nombres.

probe.py <nom> module <arguments...>   python -m <arguments>, sortie JSON gardée
probe.py <nom> tests <chemin>          pytest, comptes et raisons des sauts
Le code de sortie de la sonde est publié, jamais transformé : une sonde rouge
reste rouge dans le fichier, le job sert seulement à la mesurer.
"""
import json, os, re, subprocess, sys, time
from pathlib import Path

BAD = re.compile(r"\.(opus|wav|mp3|ogg|flac)\b|seg-\d{6}|\d{8}T\d{6}Z|hf_|gh[pousr]_|https?://|/home/|/tmp/", re.I)
name, kind, *args = sys.argv[1:]
out = Path(os.environ["RESULT_DIR"]) / f"{name}.json"


def clean(x):
    if isinstance(x, dict):
        return {k: clean(v) for k, v in x.items() if not BAD.search(k)}
    if isinstance(x, list):
        return [clean(v) for v in x[:200]]
    if isinstance(x, str):
        return "masqué" if BAD.search(x) else x[:600]
    return x


t0 = time.time()
sha = subprocess.run(["git", "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
if kind == "module":
    p = subprocess.run([sys.executable, "-m", *args], capture_output=True, text=True)
    text = p.stdout
    report = None
    for m in re.finditer(r"^\{", text, re.M):
        try:
            report = json.JSONDecoder().raw_decode(text[m.start():])[0]
            break
        except ValueError:
            pass
    body = {"commande": "python -m " + " ".join(args), "rapport": clean(report)}
    if report is None:
        body["erreur"] = sorted(set(re.findall(r"\b[A-Z][A-Za-z]*(?:Error|Exception)\b", p.stderr)))
        body["dernieres_lignes_sures"] = [l[:200] for l in (text + p.stderr).splitlines()[-8:] if not BAD.search(l)]
else:
    xml = Path(os.environ["RESULT_DIR"]).parent / f"{name}.xml"
    p = subprocess.run([sys.executable, "-m", "pytest", "-q", f"--junitxml={xml}", *args], capture_output=True, text=True)
    import xml.etree.ElementTree as ET
    cases = [
        {
            "test": f"{c.get('classname', '').split('.')[-1]}::{c.get('name', '').split('[')[0]}",
            "etat": next((k.tag for k in c if k.tag in ("failure", "error", "skipped")), "passed"),
            "raison": next((clean((k.get("message") or "")[:500]) for k in c if k.tag in ("failure", "error", "skipped")), None),
        }
        for c in ET.parse(xml).iter("testcase")
    ] if xml.exists() else []
    body = {"commande": "pytest " + " ".join(args), "tests": cases,
            "comptes": {s: sum(c["etat"] == s for c in cases) for s in ("passed", "failure", "error", "skipped")}}
body = {"nom": name, "commit": sha, "code_sortie": p.returncode, "secondes": round(time.time() - t0), "coeurs": os.cpu_count(), **body}
out.write_text(json.dumps(body, ensure_ascii=False, indent=1), encoding="utf-8")
print(name, "code", p.returncode)
