"""Passages courts (ISC-14) recalculés sur le tirage scellé.

Le drapeau `short` est figé dans le tirage : les six heures sont rejouées (modèle livré et ina),
le tirage est refait avec la même graine, et seul `short` est repris si tout le reste est identique.
Réponses et extraits inchangés. Ne sortent que des chiffres agrégés."""
import json, os, sys, tempfile
from pathlib import Path

ROOT = Path(os.environ["CIBLE"])
CORPUS = Path(os.environ["CORPUS_DIR"])
sys.path.insert(0, str(ROOT / "scripts/corpus"))
import sondage_tirage
from antenly_api.eval import sondage
from antenly_api.eval.segmentation import DEFAULT_SEED

tirage = CORPUS / "sondage-2026-12-27/tirage/tirage.json"
reponses = ROOT / "data/annotation/fr04-lots/manifest-test-continu-v1.json"
plan, answers = sondage.read(reponses, tirage)  # vérifie l'empreinte du tirage scellé
heures = [{"station": s, "file": f"sondage-2026-12-27/{s}.opus", "start_ms": 120_000}
          for s in sondage_tirage.STATIONS]
with tempfile.TemporaryDirectory() as tmp:
    neuf = sondage.draw(sondage_tirage.analyse(heures, CORPUS, Path(tmp)), plan["seed"])
neuf = json.loads(json.dumps(neuf))


def sans_short(p):
    return {**p, "windows": [{k: v for k, v in w.items() if k != "short"} for w in p["windows"]]}


ecarts = sum(a != b for a, b in zip(sans_short(plan)["windows"], sans_short(neuf)["windows"]))
identique = sans_short(plan) == sans_short(neuf)
out = {"tirage_reproduit": identique, "fenetres": len(plan["windows"]), "fenetres_differentes": ecarts}
if identique:
    wanted = {"split": True, "per_class": True, "per_station": True, "overlap_flag": True}
    avant = sondage.segmentation_report(plan, answers, wanted, DEFAULT_SEED)
    apres = sondage.segmentation_report(neuf, answers, wanted, DEFAULT_SEED)
    out |= {
        "drapeaux_changes": sum(a["short"] != b["short"] for a, b in zip(plan["windows"], neuf["windows"])),
        "courts_avant": avant["short_passages"], "courts_apres": apres["short_passages"],
        "reste_identique": {k: v for k, v in avant.items() if k != "short_passages"}
                           == {k: v for k, v in apres.items() if k != "short_passages"},
    }
res = Path(os.environ["RESULT_DIR"])
res.mkdir(parents=True, exist_ok=True)
(res / "courts.json").write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")))
