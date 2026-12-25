#!/usr/bin/env python3
"""Masque, dans un dossier d'archive, les lignes signalées par gitleaks.

  python3 -I mask-findings.py <dossier> <rapport gitleaks.json> <liste des masquages>

La ligne entière est remplacée, jamais la seule valeur : un secret coupé par la règle ne
laisse pas de morceau. La liste reçoit « règle fichier:ligne », jamais un contenu.
Le résultat n'est pas cru sur parole : l'appelant relance gitleaks.
"""

import json
import os
import re
import sys


def main() -> int:
    root, report, journal = os.path.realpath(sys.argv[1]), sys.argv[2], sys.argv[3]
    with open(report, encoding="utf-8") as handle:
        findings = json.load(handle)
    targets: dict[str, dict[int, str]] = {}
    for finding in findings:
        path = os.path.realpath(finding["File"])
        if not path.startswith(root + os.sep) or not os.path.isfile(path):
            return 1
        rule = re.sub(r"[^a-z0-9-]", "_", finding["RuleID"].lower())
        for line in range(finding["StartLine"], finding["EndLine"] + 1):
            targets.setdefault(path, {})[line] = rule
    if not targets:
        return 1
    notes = []
    for path, lines in sorted(targets.items()):
        with open(path, "rb") as handle:
            content = handle.read().split(b"\n")
        for number, rule in sorted(lines.items()):
            if not 1 <= number <= len(content):
                return 1
            content[number - 1] = f"[ligne masquée : {rule}]".encode()
            notes.append(f"{rule} {os.path.relpath(path, root)}:{number}\n")
        with open(path, "wb") as handle:
            handle.write(b"\n".join(content))
    with open(journal, "a", encoding="utf-8") as handle:
        handle.writelines(notes)
    return 0


if __name__ == "__main__":
    sys.exit(main())
