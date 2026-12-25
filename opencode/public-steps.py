#!/usr/bin/env python3
"""Garde des sorties publiques : une nouvelle étape est privée, ou relue.

Chaque étape `run` d'un workflow doit basculer en privé (`pub_private`, public-log.sh) ou figurer
dans opencode/public-steps.txt avec l'empreinte de son texte. Modifier une étape publique change
son empreinte : elle doit être relue. Même règle pour un dépôt récupéré par actions/checkout
(il affiche les branches) et pour un artefact public.

  public-steps.py check     code 1 et liste des écarts
  public-steps.py update    réécrit la liste, À RELIRE dans le diff avant de committer
"""
import glob
import hashlib
import os
import re
import sys

import yaml

HERE = os.path.dirname(os.path.abspath(__file__))
LIST = os.path.join(HERE, "public-steps.txt")
HEAD = """# Étapes à sortie publique, relues une par une : ni texte d'agent, ni contenu d'une cible.
# Régénérer : python3 opencode/public-steps.py update, puis relire le diff.
"""


def steps():
    for path in sorted(glob.glob(os.path.join(HERE, "..", ".github", "workflows", "*.yml"))):
        with open(path, encoding="utf-8") as fh:
            jobs = yaml.safe_load(fh).get("jobs") or {}
        for job, spec in jobs.items():
            for n, step in enumerate(spec.get("steps") or []):
                yield os.path.basename(path), job, n, step


def found():
    out = {}
    for wf, job, n, step in steps():
        run, uses = step.get("run"), str(step.get("uses") or "")
        opts = step.get("with") or {}
        name = step.get("name") or step.get("id") or "#%d" % n
        if run and not re.search(r"^pub_private ", run, re.M):
            text = run
        elif uses.startswith("actions/upload-artifact") or (
            uses.startswith("actions/checkout") and opts.get("repository")
        ):
            text = uses + repr(sorted(opts.items()))
        else:
            continue
        digest = hashlib.sha256(text.encode()).hexdigest()[:16]
        out["%s\t%s\t%s" % (digest, wf, job)] = name
    return out


def main():
    cmd = sys.argv[1] if len(sys.argv) == 2 else ""
    now = found()
    if cmd == "update":
        with open(LIST, "w", encoding="utf-8") as fh:
            fh.write(HEAD + "\n".join(sorted(now, key=lambda r: r.split("\t")[1:])) + "\n")
        return 0
    if cmd != "check":
        print(__doc__)
        return 2
    with open(LIST, encoding="utf-8") as fh:
        known = {line.rstrip("\n") for line in fh if line.strip() and not line.startswith("#")}
    for row in sorted(set(now) - known):
        print("non relue : %s\t%s" % (row, now[row]))
    for row in sorted(known - set(now)):
        print("périmée : " + row)
    return 0 if set(now) == known else 1


if __name__ == "__main__":
    sys.exit(main())
