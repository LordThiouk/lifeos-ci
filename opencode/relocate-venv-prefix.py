#!/usr/bin/env python3
"""Reloge shebang/symlinks d'un préfixe (sync_tmp) vers un autre (sealed_work).

uv écrit des chemins absolus vers la copie jetable ; après rm sync_tmp,
« Failed to spawn: pytest » (ENOENT). Usage :

  relocate-venv-prefix.py <old_prefix> <new_prefix> <root>
"""
from __future__ import annotations

import os
import sys


def rewrite_shebang(path: str, old: str, new: str) -> None:
    try:
        with open(path, "r", encoding="utf-8", errors="surrogateescape") as fh:
            lines = fh.readlines()
    except OSError:
        return
    if not lines:
        return
    prefix = "#!" + old
    if not (lines[0].startswith(prefix + "/") or lines[0] == prefix + "\n"):
        return
    lines[0] = "#!" + new + lines[0][len(prefix) :]
    with open(path, "w", encoding="utf-8", errors="surrogateescape") as fh:
        fh.writelines(lines)


def rewrite_symlink(path: str, old: str, new: str) -> None:
    try:
        target = os.readlink(path)
    except OSError:
        return
    if not (target == old or target.startswith(old + "/")):
        return
    os.remove(path)
    os.symlink(new + target[len(old) :], path)


def main() -> int:
    if len(sys.argv) != 4:
        print(
            "usage: relocate-venv-prefix.py <old_prefix> <new_prefix> <root>",
            file=sys.stderr,
        )
        return 2
    old, new, root = sys.argv[1], sys.argv[2], sys.argv[3]
    if not old or not new or old == new:
        print("relocate-venv-prefix: préfixes invalides", file=sys.stderr)
        return 2
    # Collecter puis réécrire : éviter les surprises mid-walk.
    links: list[str] = []
    scripts: list[str] = []
    for dirpath, dirnames, filenames in os.walk(root, followlinks=False):
        for name in dirnames + filenames:
            path = os.path.join(dirpath, name)
            if os.path.islink(path):
                links.append(path)
        parts = dirpath.replace("\\", "/").split("/")
        if len(parts) >= 2 and parts[-2] == ".venv" and parts[-1] == "bin":
            for name in filenames:
                path = os.path.join(dirpath, name)
                if os.path.isfile(path) and not os.path.islink(path):
                    scripts.append(path)
    for path in links:
        rewrite_symlink(path, old, new)
    for path in scripts:
        rewrite_shebang(path, old, new)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
