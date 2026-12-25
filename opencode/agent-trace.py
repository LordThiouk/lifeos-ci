#!/usr/bin/env python3
"""Trace des sessions opencode (agent principal ET sous-agents enfants).

opencode 1.19.x range ses sessions dans une base SQLite
(<HOME>/.local/share/opencode/opencode.db) : table `session` (id, parent_id,
agent, time_created), `message` et `part` (JSON dans `data`). Un sous-agent lancé
par l'outil `task` est une session enfant (parent_id non nul).

Sous-commandes (aucune ne lit ni n'imprime de secret : le texte brut exporté doit
ensuite passer par redact-log.sh, comme tous les journaux internes) :

  export --home DIR --out DIR [--since-ms N] [--expect AGENT] [--forbid A,B]
      écrit DIR/agents.json (métadonnées sans contenu) et un journal brut par
      session DIR/session-NN-<agent>-<id>.log. Ne échoue jamais : base absente ou
      illisible => agents.json avec "db_missing": true.
  gate --meta FILE --expect AGENT [--forbid A,B]
      porte fail-closed : chaque session racine doit être menée par AGENT, aucune
      session (racine ou enfant) ne doit être menée par un agent interdit (agent
      par défaut). Code 0 = ok, 1 = refus. Affiche le tableau étape -> sous-agents.
  delta --home DIR --state FILE [--since-ms N]
      affiche (stdout) uniquement les nouveautés depuis le dernier appel : nouvelles
      sessions et appels d'outils des sous-agents. Texte privé : jamais dans un log public.
      --counts FILE écrit en plus un tableau neutre par agent (agent, sessions, outils,
      erreurs), seule partie publiable.
"""
import argparse
import json
import os
import re
import shutil
import sqlite3
import sys
import tempfile

DB_REL = os.path.join(".local", "share", "opencode", "opencode.db")
# Journal de session : destiné à la seule archive privée, donc complet (borne anti-emballement).
MAX_PART = int(os.environ.get("OC_TRACE_MAX_PART") or 400000)
MAX_INPUT_LIVE = 160


def open_snapshot(home):
    """Copie base + WAL + SHM dans un dossier temporaire puis ouvre la copie
    (l'agent peut encore écrire ; on ne touche jamais à l'original)."""
    src = os.path.join(home, DB_REL)
    if not os.path.isfile(src):
        return None, None
    tmp = tempfile.mkdtemp(prefix="agent-trace-")
    try:
        for suffix in ("", "-wal", "-shm"):
            if os.path.isfile(src + suffix):
                shutil.copy2(src + suffix, os.path.join(tmp, "db" + suffix))
        conn = sqlite3.connect(os.path.join(tmp, "db"))
        conn.row_factory = sqlite3.Row
        conn.execute("select count(*) from session").fetchone()
        return conn, tmp
    except Exception:
        shutil.rmtree(tmp, ignore_errors=True)
        return None, None


def jload(text):
    try:
        v = json.loads(text)
        return v if isinstance(v, dict) else {}
    except Exception:
        return {}


def load_sessions(conn, since_ms):
    rows = conn.execute(
        "select id, parent_id, agent, time_created from session "
        "where time_created >= ? order by time_created, id",
        (since_ms,),
    ).fetchall()
    ids = {r["id"] for r in rows}
    out = []
    for r in rows:
        agent = r["agent"] or ""
        if not agent:
            m = conn.execute(
                "select data from message where session_id = ? order by time_created limit 1",
                (r["id"],),
            ).fetchone()
            if m:
                agent = str(jload(m["data"]).get("agent") or "")
        out.append(
            {
                "id": r["id"],
                "parent_id": r["parent_id"] if r["parent_id"] in ids else None,
                "has_outer_parent": bool(r["parent_id"]) and r["parent_id"] not in ids,
                "agent": agent,
                "time_created": r["time_created"],
            }
        )
    by_id = {s["id"]: s for s in out}
    for s in out:
        depth, cur, guard = 0, s, 0
        while cur["parent_id"] and cur["parent_id"] in by_id and guard < 50:
            cur = by_id[cur["parent_id"]]
            depth += 1
            guard += 1
        s["depth"] = depth
    return out


def clip(text, n):
    text = "" if text is None else str(text)
    return text if len(text) <= n else text[:n] + "…[+%d]" % (len(text) - n)


def part_lines(data):
    t = data.get("type")
    if t == "text":
        return ["texte: " + clip(data.get("text"), MAX_PART)]
    if t == "tool":
        st = data.get("state") or {}
        inp = json.dumps(st.get("input"), ensure_ascii=False, sort_keys=True) if st.get("input") is not None else ""
        lines = ["outil=%s statut=%s" % (data.get("tool"), st.get("status"))]
        if inp:
            lines.append("  entrée: " + clip(inp, MAX_PART))
        if st.get("output"):
            lines.append("  sortie: " + clip(st.get("output"), MAX_PART))
        if st.get("error"):
            lines.append("  erreur: " + clip(st.get("error"), MAX_PART))
        return lines
    if t == "reasoning":
        return ["raisonnement: [%d car.]" % len(str(data.get("text") or ""))]
    return []


def safe(name):
    return re.sub(r"[^A-Za-z0-9._-]+", "_", name or "inconnu").strip("_")[:40] or "inconnu"


def cmd_export(a):
    os.makedirs(a.out, exist_ok=True)
    meta = {"schema": 1, "expect": a.expect or "", "forbid": split(a.forbid), "db_missing": False, "sessions": []}
    conn, tmp = open_snapshot(a.home)
    if conn is None:
        meta["db_missing"] = True
    else:
        try:
            sessions = load_sessions(conn, a.since_ms)
            for n, s in enumerate(sessions, 1):
                msgs = conn.execute(
                    "select id, data from message where session_id = ? order by time_created, id",
                    (s["id"],),
                ).fetchall()
                n_tools = 0
                lines = [
                    "=== session %s agent=%s parent=%s profondeur=%d ===" % (
                        s["id"], s["agent"] or "?", s["parent_id"] or "-", s["depth"])
                ]
                for m in msgs:
                    md = jload(m["data"])
                    lines.append("--- message %s role=%s agent=%s" % (m["id"], md.get("role"), md.get("agent") or md.get("mode") or "?"))
                    for p in conn.execute(
                        "select data from part where message_id = ? order by time_created, id", (m["id"],)
                    ):
                        pd = jload(p["data"])
                        if pd.get("type") == "tool":
                            n_tools += 1
                        lines.extend(part_lines(pd))
                fname = "session-%02d-%s-%s.log" % (n, safe(s["agent"]), safe(s["id"][-8:]))
                with open(os.path.join(a.out, fname), "w", encoding="utf-8") as fh:
                    fh.write("\n".join(lines) + "\n")
                meta["sessions"].append(
                    {
                        "id": s["id"],
                        "parent_id": s["parent_id"],
                        "depth": s["depth"],
                        "agent": s["agent"],
                        "messages": len(msgs),
                        "tools": n_tools,
                        "file": fname,
                    }
                )
        finally:
            conn.close()
            shutil.rmtree(tmp, ignore_errors=True)
    with open(os.path.join(a.out, "agents.json"), "w", encoding="utf-8") as fh:
        json.dump(meta, fh, ensure_ascii=False, indent=1)
    table = render_table(meta)
    with open(os.path.join(a.out, "agents.table.log"), "w", encoding="utf-8") as fh:
        fh.write(table)
    print("agent-trace: %d session(s) exportée(s)%s" % (
        len(meta["sessions"]), " (base opencode introuvable)" if meta["db_missing"] else ""))
    return 0


def split(v):
    return [x for x in (v or "").split(",") if x]


def render_table(meta):
    lines = ["sous-agents opencode de l'étape (session -> agent) :"]
    if meta.get("db_missing"):
        lines.append("  (base opencode introuvable)")
    for s in meta.get("sessions", []):
        lines.append(
            "  %s%s | agent=%s | parent=%s | messages=%d | outils=%d"
            % ("  " * s["depth"], s["id"][-10:], s["agent"] or "?", (s["parent_id"] or "-")[-10:], s["messages"], s["tools"])
        )
    if not meta.get("sessions"):
        lines.append("  (aucune session)")
    return "\n".join(lines) + "\n"


def cmd_gate(a):
    try:
        with open(a.meta, encoding="utf-8") as fh:
            meta = json.load(fh)
    except Exception as exc:
        print("::error::porte sous-agents : métadonnées illisibles (%s)" % type(exc).__name__)
        return 1
    forbid = set(split(a.forbid)) | set(meta.get("forbid") or [])
    sessions = meta.get("sessions") or []
    print(render_table(meta), end="")
    if meta.get("db_missing") or not sessions:
        print("::error::porte sous-agents : aucune session opencode prouvant que %s a mené l'étape" % a.expect)
        return 1
    bad = []
    roots = [s for s in sessions if s["depth"] == 0]
    if not roots:
        bad.append("aucune session racine")
    for s in roots:
        if s["agent"] != a.expect:
            bad.append("session racine %s menée par '%s' au lieu de '%s'" % (s["id"][-10:], s["agent"] or "?", a.expect))
    for s in sessions:
        if s["agent"] in forbid:
            bad.append("session %s menée par l'agent interdit '%s'" % (s["id"][-10:], s["agent"]))
    if bad:
        for b in bad:
            print("::error::porte sous-agents : %s" % b)
        return 1
    print("porte sous-agents : OK (%d session(s), racine = %s)" % (len(sessions), a.expect))
    return 0


def cmd_delta(a):
    state = {"sessions": [], "parts": {}}
    try:
        with open(a.state, encoding="utf-8") as fh:
            state.update(json.load(fh))
    except Exception:
        pass
    seen_s = set(state["sessions"])
    seen_p = dict(state["parts"])
    conn, tmp = open_snapshot(a.home)
    if conn is None:
        return 0
    out = []
    counts = {}
    try:
        sessions = load_sessions(conn, a.since_ms)
        names = {s["id"]: s["agent"] or "?" for s in sessions}
        for s in sessions:
            counts.setdefault(names[s["id"]], [0, 0, 0])[0] += 1
        for s in sessions:
            if s["id"] not in seen_s:
                seen_s.add(s["id"])
                out.append("[sous-agents] session %s agent=%s parent=%s" % (
                    s["id"][-10:], s["agent"] or "?", (s["parent_id"] or "-")[-10:]))
        for p in conn.execute(
            "select p.id, p.session_id, p.data from part p "
            "join session s on s.id = p.session_id where s.time_created >= ? "
            "order by p.time_created, p.id", (a.since_ms,)
        ):
            d = jload(p["data"])
            if d.get("type") != "tool":
                continue
            st = d.get("state") or {}
            key = str(st.get("status"))
            row = counts.setdefault(names.get(p["session_id"], "?"), [0, 0, 0])
            row[1] += 1
            row[2] += key == "error"
            if seen_p.get(p["id"]) == key:
                continue
            seen_p[p["id"]] = key
            inp = json.dumps(st.get("input"), ensure_ascii=False, sort_keys=True) if st.get("input") is not None else ""
            out.append("[sous-agents] %s/%s outil=%s statut=%s %s" % (
                names.get(p["session_id"], "?"), p["session_id"][-10:], d.get("tool"), key,
                clip(inp, MAX_INPUT_LIVE)))
    finally:
        conn.close()
        shutil.rmtree(tmp, ignore_errors=True)
    tmp_state = a.state + ".tmp"
    with open(tmp_state, "w", encoding="utf-8") as fh:
        json.dump({"sessions": sorted(seen_s), "parts": seen_p}, fh)
    os.replace(tmp_state, a.state)
    if a.counts:
        with open(a.counts, "w", encoding="utf-8") as fh:
            for name in sorted(counts):
                fh.write("%s\t%d\t%d\t%d\n" % (safe(name), *counts[name]))
    for line in out[:200]:
        print(line.replace("\n", " "))
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    e = sub.add_parser("export")
    e.add_argument("--home", required=True)
    e.add_argument("--out", required=True)
    e.add_argument("--since-ms", type=int, default=0)
    e.add_argument("--expect", default="")
    e.add_argument("--forbid", default="")
    g = sub.add_parser("gate")
    g.add_argument("--meta", required=True)
    g.add_argument("--expect", required=True)
    g.add_argument("--forbid", default="")
    d = sub.add_parser("delta")
    d.add_argument("--home", required=True)
    d.add_argument("--state", required=True)
    d.add_argument("--counts", default="")
    d.add_argument("--since-ms", type=int, default=0)
    a = ap.parse_args()
    return {"export": cmd_export, "gate": cmd_gate, "delta": cmd_delta}[a.cmd](a)


if __name__ == "__main__":
    sys.exit(main())
