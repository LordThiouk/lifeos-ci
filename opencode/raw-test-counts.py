#!/usr/bin/env python3
"""Compteurs passed/failed/skipped des sorties de tests brutes (privés)."""
import argparse
import hashlib
import json
import os
import re
import sys


def norm_cmd(cmd):
    c = " ".join(str(cmd or "").strip().split())
    while True:
        m = re.match(r"^cd\s+\S+\s*&&\s*(.*)$", c)
        if not m:
            break
        c = m.group(1).strip()
    return c


def cmd_hash(cmd):
    return hashlib.sha256(norm_cmd(cmd).encode("utf-8", "replace")).hexdigest()[:16]


CARGO_RE = re.compile(
    r"test result: (?:ok|FAILED)\.\s+(\d+) passed;\s+(\d+) failed;\s+(\d+) ignored;"
)
FLUTTER_RE = re.compile(
    r"^\s*\d+:\d+\s+\+(\d+)(?:\s+~(\d+))?(?:\s+-(\d+))?\s*:"
)
PYTEST_TIME_RE = re.compile(r"\bin\s+[0-9]+(?:\.[0-9]+)?s\b")
PYTEST_TOKEN_RE = re.compile(r"\b(\d+)\s+(passed|failed|skipped|errors?)\b")
JEST_TOKEN_RE = re.compile(r"\b(\d+)\s+(passed|failed|skipped|todo)\b")
BUN_PASS_RE = re.compile(r"^\s*(\d+)\s+pass\s*$")
BUN_FAIL_RE = re.compile(r"^\s*(\d+)\s+fail\s*$")
BUN_SKIP_RE = re.compile(r"^\s*(\d+)\s+skip\s*$")
PHPUNIT_OK_RE = re.compile(r"^OK\s+\((\d+)\s+tests?,")
PHPUNIT_LARAVEL_RE = re.compile(r"^Tests:\s+(.*)$")
PHPUNIT_PLAIN_RE = re.compile(r"^Tests:\s+(\d+)(?:\s*,|$)")


def parse_output(text):
    p = f = s = 0
    bun_p = bun_f = bun_s = 0
    php_total = None
    php_skip = 0
    php_fail = 0

    for raw in (text or "").splitlines():
        line = raw.rstrip("\r")
        if not line.strip():
            continue

        m = CARGO_RE.search(line)
        if m:
            p += int(m.group(1))
            f += int(m.group(2))
            s += int(m.group(3))
            continue

        m = FLUTTER_RE.match(line)
        if m:
            p = int(m.group(1))
            s = int(m.group(2) or 0)
            f = int(m.group(3) or 0)
            continue

        if PYTEST_TIME_RE.search(line):
            toks = PYTEST_TOKEN_RE.findall(line)
            if toks:
                lp = lf = ls = 0
                for n, kind in toks:
                    n = int(n)
                    if kind == "passed":
                        lp += n
                    elif kind == "failed":
                        lf += n
                    else:
                        ls += n
                p, f, s = lp, lf, ls
                continue

        if re.match(r"^\s*Tests(?::|\s)", line):
            tokens = JEST_TOKEN_RE.findall(line)
            if tokens:
                lp = lf = ls = 0
                for n, kind in tokens:
                    n = int(n)
                    if kind == "passed":
                        lp += n
                    elif kind == "failed":
                        lf += n
                    else:
                        ls += n
                p, f, s = lp, lf, ls
                continue

        m = BUN_PASS_RE.match(line)
        if m:
            bun_p = int(m.group(1))
            p, f, s = bun_p, bun_f, bun_s
            continue
        m = BUN_FAIL_RE.match(line)
        if m:
            bun_f = int(m.group(1))
            p, f, s = bun_p, bun_f, bun_s
            continue
        m = BUN_SKIP_RE.match(line)
        if m:
            bun_s = int(m.group(1))
            p, f, s = bun_p, bun_f, bun_s
            continue

        m = PHPUNIT_OK_RE.match(line)
        if m:
            p, f, s = int(m.group(1)), 0, 0
            continue

        m = PHPUNIT_LARAVEL_RE.match(line)
        if m and " passed" in line:
            lp = lf = ls = 0
            for n, kind in re.findall(
                r"(\d+)\s+(passed|failed|skipped)", line
            ):
                n = int(n)
                if kind == "passed":
                    lp += n
                elif kind == "failed":
                    lf += n
                else:
                    ls += n
            p, f, s = lp, lf, ls
            continue

        m = PHPUNIT_PLAIN_RE.match(line)
        if m and " passed" not in line:
            php_total = int(m.group(1))
            for n in re.findall(
                r"(?:Skipped|Incomplete|Risky):\s*(\d+)", line
            ):
                php_skip += int(n)
            s = php_skip
            continue

        if php_total is not None:
            for n in re.findall(
                r"(?:Skipped|Incomplete|Risky):\s*(\d+)", line
            ):
                php_skip += int(n)
                s = php_skip

    if php_total is not None:
        p = max(0, php_total - php_skip - php_fail)
        f = php_fail
        s = php_skip

    return p, f, s


def parse_log_blocks(text):
    blocks = []
    cur = None
    for raw in (text or "").splitlines():
        line = raw.rstrip("\r")
        if line.startswith("### verify-test-cmd: "):
            if cur is not None:
                blocks.append(cur)
            cur = {"cmd": line[len("### verify-test-cmd: ") :], "lines": []}
        elif line.startswith("### rc="):
            if cur is not None:
                cur["rc"] = line[len("### rc=") :].split()[0] if line[len("### rc=") :].split() else ""
                blocks.append(cur)
                cur = None
        elif cur is not None:
            cur["lines"].append(line)
    if cur is not None:
        blocks.append(cur)

    out = []
    for idx, b in enumerate(blocks):
        p, f, s = parse_output("\n".join(b["lines"]))
        out.append(
            {
                "index": idx,
                "hash": cmd_hash(b["cmd"]),
                "passed": p,
                "failed": f,
                "skipped": s,
                "total": p + f + s,
            }
        )
    return out


def parse_compact(text):
    obs = []
    for item in re.split(r"[,;\n]+", (text or "").strip()):
        item = item.strip()
        if not item:
            continue
        parts = item.split(":")
        if len(parts) != 4:
            continue
        h, p, f, s = parts
        if not re.fullmatch(r"[0-9a-f]{1,64}", h):
            continue
        if not all(re.fullmatch(r"[0-9]+", x) for x in (p, f, s)):
            continue
        obs.append({"hash": h, "passed": int(p), "failed": int(f), "skipped": int(s)})
    return obs


def reference_observations(path=None, compact=None):
    if compact:
        return parse_compact(compact)
    if not path:
        return []
    with open(path, "r", encoding="utf-8", errors="replace") as fh:
        text = fh.read()
    stripped = text.lstrip()
    if stripped.startswith("["):
        try:
            data = json.loads(text)
            obs = []
            for item in data:
                if isinstance(item, dict) and "hash" in item:
                    obs.append(
                        {
                            "hash": str(item.get("hash")),
                            "passed": int(item.get("passed") or 0),
                            "failed": int(item.get("failed") or 0),
                            "skipped": int(item.get("skipped") or 0),
                        }
                    )
            return obs
        except Exception:
            return []
    if "### verify-test-cmd:" in text:
        return [
            {
                "hash": b["hash"],
                "passed": b["passed"],
                "failed": b["failed"],
                "skipped": b["skipped"],
            }
            for b in parse_log_blocks(text)
        ]
    return parse_compact(text)


def parse_trace_dir(root):
    obs = []
    if not root or not os.path.isdir(root):
        return obs
    for dirpath, _dirs, files in os.walk(root):
        for fn in sorted(files):
            if not (fn.startswith("session-") and fn.endswith(".log")):
                continue
            path = os.path.join(dirpath, fn)
            try:
                with open(path, "r", encoding="utf-8", errors="replace") as fh:
                    lines = fh.read().splitlines()
            except OSError:
                continue
            cmd = None
            output = None
            in_out = False

            def flush():
                nonlocal cmd, output
                if cmd and output:
                    p, f, s = parse_output("\n".join(output))
                    if p + f + s > 0:
                        obs.append((cmd_hash(cmd), p, f, s))
                cmd = None
                output = None

            for line in lines:
                if line.startswith("outil="):
                    flush()
                    in_out = False
                    continue
                if line.startswith("  entrée: "):
                    flush()
                    in_out = False
                    raw = line[len("  entrée: ") :]
                    try:
                        data = json.loads(raw)
                    except Exception:
                        data = {}
                    if isinstance(data, dict):
                        c = data.get("command") or data.get("cmd")
                        if isinstance(c, str):
                            cmd = c
                    continue
                if line.startswith("  sortie: "):
                    in_out = True
                    output = [line[len("  sortie: ") :]]
                    continue
                if line.startswith("  erreur: ") or line.startswith("--- message ") or line.startswith("=== session "):
                    flush()
                    in_out = False
                    continue
                if in_out and output is not None:
                    output.append(line)
            flush()
    return obs


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_tot = sub.add_parser("totals")
    p_tot.add_argument("--log", required=True)
    p_ref = sub.add_parser("ref")
    p_ref.add_argument("--log", required=True)
    p_trace = sub.add_parser("trace")
    p_trace.add_argument("--dir", required=True)
    p_skip = sub.add_parser("check-skips")
    p_skip.add_argument("--log", required=True)
    p_skip.add_argument("--reference")
    p_skip.add_argument("--reference-counts")

    a = ap.parse_args()
    if a.cmd == "totals":
        with open(a.log, "r", encoding="utf-8", errors="replace") as fh:
            blocks = parse_log_blocks(fh.read())
        p = sum(b["passed"] for b in blocks)
        f = sum(b["failed"] for b in blocks)
        s = sum(b["skipped"] for b in blocks)
        print("passed=%d failed=%d skipped=%d" % (p, f, s))
        return 0
    if a.cmd == "ref":
        with open(a.log, "r", encoding="utf-8", errors="replace") as fh:
            blocks = parse_log_blocks(fh.read())
        print(
            ",".join(
                "%s:%d:%d:%d" % (b["hash"], b["passed"], b["failed"], b["skipped"])
                for b in blocks
            )
        )
        return 0
    if a.cmd == "trace":
        obs = parse_trace_dir(a.dir)
        print(",".join("%s:%d:%d:%d" % o for o in obs))
        return 0
    if a.cmd == "check-skips":
        with open(a.log, "r", encoding="utf-8", errors="replace") as fh:
            blocks = parse_log_blocks(fh.read())
        refs = reference_observations(a.reference, a.reference_counts)
        ref_skips = {}
        for r in refs:
            h = r["hash"]
            s = int(r["skipped"])
            if h not in ref_skips or s < ref_skips[h]:
                ref_skips[h] = s
        for b in blocks:
            if b["skipped"] <= 0:
                continue
            if b["passed"] == 0 and b["failed"] == 0:
                print("tests sautés (environnement incomplet)")
                return 1
            if b["hash"] in ref_skips and b["skipped"] > ref_skips[b["hash"]]:
                print("tests sautés (environnement incomplet)")
                return 1
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
