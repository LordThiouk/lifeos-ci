#!/usr/bin/env python3
"""Reloge chemins absolus d'un préfixe (sync_tmp) vers un autre (sealed_work).

uv écrit des shebang/symlinks ABSOLUS et des .pth éditables vers la copie
jetable ; après rm sync_tmp → « Failed to spawn: pytest » (ENOENT) ou
ModuleNotFoundError sur le paquet projet. Usage :

  relocate-venv-prefix.py <old_prefix> <new_prefix> <root>
"""
from __future__ import annotations

import os
import sys

# Fichiers texte sous .venv susceptibles de contenir l'absolu sync_tmp.
_TEXT_SUFFIXES = (
    ".pth",
    ".json",
    ".txt",
    ".record",
    ".egg-link",
)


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


def rewrite_text_abs(path: str, old: str, new: str) -> None:
    """Remplace old→new dans les fichiers texte (ex. _editable_impl_*.pth)."""
    try:
        with open(path, "r", encoding="utf-8", errors="surrogateescape") as fh:
            data = fh.read()
    except (OSError, UnicodeError):
        return
    if old not in data:
        return
    data = data.replace(old, new)
    try:
        with open(path, "w", encoding="utf-8", errors="surrogateescape") as fh:
            fh.write(data)
    except OSError:
        return


def _under_venv(path: str) -> bool:
    parts = path.replace("\\", "/").split("/")
    return ".venv" in parts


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
    texts: list[str] = []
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
        if _under_venv(dirpath):
            for name in filenames:
                path = os.path.join(dirpath, name)
                if os.path.islink(path) or not os.path.isfile(path):
                    continue
                lower = name.lower()
                if lower.endswith(_TEXT_SUFFIXES) or lower.startswith(
                    "_editable_impl_"
                ):
                    texts.append(path)
    for path in links:
        rewrite_symlink(path, old, new)
    for path in scripts:
        rewrite_shebang(path, old, new)
    for path in texts:
        rewrite_text_abs(path, old, new)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
