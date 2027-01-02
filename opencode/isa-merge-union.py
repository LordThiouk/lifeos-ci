#!/usr/bin/env python3
"""Union 3-way d'une ISA.md en conflit au merge-back.

Autorisé seulement si le hors-Verification fusionne proprement.
Les champs d'en-tête updated, isa_stamp et progress ne sont pas choisis :
l'appelant les recalcule ensuite via ISATool.
Chaque ligne de preuve `- ISC-…` présente d'un côté est conservée une fois,
sans réécriture. Exit 0 si l'union est écrite, 10 sinon.
"""
from __future__ import annotations

import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

HEADER_RECALC = frozenset({"updated", "isa_stamp", "progress"})
PROOF_RE = re.compile(r"^- (?:\*\*)?(ISC-[0-9]+(?:\.[0-9]+)?)\b")
VER_RE = re.compile(r"(^## Verification\s*$)([\s\S]*?)(?=^## |\Z)", re.M)
SENTINEL = "## Verification\n\n@@UNION_VERIFICATION@@\n"
FM_RE = re.compile(r"\A---\n(.*?)\n---\n?", re.S)


def die10(msg: str) -> None:
    print(f"isa-merge-union: {msg}", file=sys.stderr)
    raise SystemExit(10)


def split_isa(text: str) -> tuple[str, str]:
    m = FM_RE.match(text)
    if not m:
        die10("frontmatter ISA absent")
    return m.group(1), text[m.end() :]


def parse_fm(fm: str) -> list[tuple[str, str]]:
    rows: list[tuple[str, str]] = []
    for line in fm.splitlines():
        if not line.strip():
            continue
        if ":" not in line:
            die10("ligne de frontmatter non reconnue")
        key, val = line.split(":", 1)
        rows.append((key.strip(), val))
    return rows


def fm_map(rows: list[tuple[str, str]]) -> dict[str, str]:
    out: dict[str, str] = {}
    for key, val in rows:
        if key in out:
            die10(f"clé de frontmatter dupliquée : {key}")
        out[key] = val
    return out


def merge_frontmatter(base: str, ours: str, theirs: str) -> str:
    b, o, t = fm_map(parse_fm(base)), fm_map(parse_fm(ours)), fm_map(parse_fm(theirs))
    keys: list[str] = []
    for src in (parse_fm(ours), parse_fm(theirs), parse_fm(base)):
        for key, _ in src:
            if key not in keys:
                keys.append(key)
    merged: list[str] = []
    for key in keys:
        if key in HEADER_RECALC:
            # Valeur provisoire : ISATool réécrit progress / updated / isa_stamp.
            raw = o.get(key, t.get(key, b.get(key, "")))
            merged.append(f"{key}:{raw}")
            continue
        bv, ov, tv = b.get(key), o.get(key), t.get(key)
        if ov == tv:
            chosen = ov
        elif ov == bv:
            chosen = tv
        elif tv == bv:
            chosen = ov
        else:
            die10(f"conflit de frontmatter hors en-tête recalculé : {key}")
        if chosen is None:
            continue
        merged.append(f"{key}:{chosen}")
    return "\n".join(merged)


def extract_verification(body: str) -> tuple[str, str]:
    m = VER_RE.search(body)
    if not m:
        die10("section Verification absente")
    return body[: m.start()] + SENTINEL + body[m.end() :], m.group(2)


def merge_file(ours: str, base: str, theirs: str) -> str:
    with tempfile.TemporaryDirectory() as td:
        p_o, p_b, p_t = Path(td) / "ours", Path(td) / "base", Path(td) / "theirs"
        p_o.write_text(ours, encoding="utf-8")
        p_b.write_text(base, encoding="utf-8")
        p_t.write_text(theirs, encoding="utf-8")
        r = subprocess.run(
            ["git", "merge-file", "-p", str(p_o), str(p_b), str(p_t)],
            check=False,
            capture_output=True,
            text=True,
        )
        if r.returncode != 0:
            die10("conflit ISA hors section Verification")
        return r.stdout


def proof_lines(section: str) -> list[str]:
    return [ln for ln in section.splitlines() if PROOF_RE.match(ln)]


def other_lines(section: str) -> list[str]:
    return [ln for ln in section.splitlines() if ln.strip() and not PROOF_RE.match(ln)]


def union_verification(base: str, ours: str, theirs: str) -> str:
    seen: set[str] = set()
    proofs: list[str] = []
    for line in proof_lines(ours) + proof_lines(theirs) + proof_lines(base):
        if line not in seen:
            seen.add(line)
            proofs.append(line)
    extras: list[str] = []
    extra_seen: set[str] = set()
    for line in other_lines(ours) + other_lines(theirs) + other_lines(base):
        if line not in extra_seen:
            extra_seen.add(line)
            extras.append(line)
    parts = extras + proofs
    if not parts:
        return "\n"
    return "\n" + "\n".join(parts) + "\n\n"


def union_isa(base: str, ours: str, theirs: str) -> str:
    b_fm, b_body = split_isa(base)
    o_fm, o_body = split_isa(ours)
    t_fm, t_body = split_isa(theirs)
    fm = merge_frontmatter(b_fm, o_fm, t_fm)
    b_rest, b_ver = extract_verification(b_body)
    o_rest, o_ver = extract_verification(o_body)
    t_rest, t_ver = extract_verification(t_body)
    rest = merge_file(o_rest, b_rest, t_rest)
    if SENTINEL not in rest:
        die10("sentinelle Verification perdue à la fusion")
    ver = union_verification(b_ver, o_ver, t_ver)
    body = rest.replace(SENTINEL, "## Verification\n" + ver, 1)
    if not body.endswith("\n"):
        body += "\n"
    return f"---\n{fm}\n---\n{body}"


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--base", required=True)
    p.add_argument("--ours", required=True)
    p.add_argument("--theirs", required=True)
    p.add_argument("--out", required=True)
    args = p.parse_args()
    base = Path(args.base).read_text(encoding="utf-8")
    ours = Path(args.ours).read_text(encoding="utf-8")
    theirs = Path(args.theirs).read_text(encoding="utf-8")
    Path(args.out).write_text(union_isa(base, ours, theirs), encoding="utf-8")


if __name__ == "__main__":
    main()
