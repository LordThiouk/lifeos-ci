#!/usr/bin/env bash
# Sous-agents dédiés : porte fail-closed (l'agent principal par défaut ne peut pas mener
# une étape), export des sessions principale + enfants, suivi live masqué, archivage
# masqué même en échec/silence, routage statique de chaque workflow d'étape.
#   opencode/tests/agent-trace-test.sh
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
root=$(cd "$here/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

py="$here/agent-trace.py"
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
TOKEN=$(fake_ghp)

# Base SQLite factice au schéma d'opencode 1.19.x (tables session, message, part).
cat > "$T/mkdb.py" <<'PY'
import json, os, sqlite3, sys
home = sys.argv[1]
plan = json.load(sys.stdin)
d = os.path.join(home, ".local/share/opencode")
os.makedirs(d, exist_ok=True)
db = os.path.join(d, "opencode.db")
if os.path.exists(db):
    os.remove(db)
c = sqlite3.connect(db)
c.executescript("""
create table session (id text primary key, parent_id text, agent text, time_created integer not null);
create table message (id text primary key, session_id text not null, time_created integer not null, data text not null);
create table part (id text primary key, message_id text not null, session_id text not null, time_created integer not null, data text not null);
""")
n = 0
for s in plan["sessions"]:
    c.execute("insert into session values (?,?,?,?)", (s["id"], s.get("parent"), s.get("agent"), s["t"]))
    n += 1
    mid = "msg_%s" % s["id"]
    c.execute("insert into message values (?,?,?,?)", (mid, s["id"], s["t"], json.dumps({"role": "assistant", "agent": s.get("msg_agent", s.get("agent"))})))
    for i, tool in enumerate(s.get("tools", [])):
        c.execute("insert into part values (?,?,?,?,?)", ("prt_%s_%d" % (s["id"], i), mid, s["id"], s["t"] + i + 1,
                  json.dumps({"type": "tool", "tool": tool["name"], "state": {"status": tool.get("status", "completed"), "input": tool.get("input", {}), "output": tool.get("output", "")}})))
c.commit()
PY
mkdb() { python3 -I "$T/mkdb.py" "$1"; } # <home> ; plan JSON sur stdin

# --- 1. porte : sous-agent dédié en racine + enfant dédié => OK ---
H1="$T/h1"; mkdir -p "$H1"
mkdb "$H1" <<EOF2
{"sessions":[
 {"id":"ses_root0000001","agent":"Architect","t":2000,"tools":[{"name":"task","input":{"subagent_type":"Anvil","prompt":"x token=$TOKEN"},"output":"ok"}]},
 {"id":"ses_child000002","parent":"ses_root0000001","agent":"Anvil","t":2100,"tools":[{"name":"read","input":{"path":"a.md"}}]}
]}
EOF2
python3 -I "$py" export --home "$H1" --out "$T/o1" --since-ms 1000 --expect Architect --forbid "Nix/LifeOS,build" >/dev/null \
  || ko "1 export a échoué"
[ -s "$T/o1/agents.json" ] && [ -s "$T/o1/agents.table.log" ] || ko "1 agents.json/table manquants"
[ "$(python3 -I -c 'import json,sys;m=json.load(open(sys.argv[1]));print(len(m["sessions"]),[s["depth"] for s in m["sessions"]])' "$T/o1/agents.json")" = "2 [0, 1]" ] \
  || ko "1 profondeurs racine/enfant incorrectes"
ls "$T"/o1/session-*-Anvil-*.log >/dev/null 2>&1 || ko "1 journal du sous-agent enfant absent"
grep -q 'outil=read' "$T"/o1/session-*-Anvil-*.log || ko "1 outils du sous-agent absents de son journal"
python3 -I "$py" gate --meta "$T/o1/agents.json" --expect Architect --forbid "Nix/LifeOS,build" >"$T/g1.txt" 2>&1 \
  || ko "1 porte devrait accepter Architect + enfant Anvil ($(tail -2 "$T/g1.txt"))"
grep -q 'agent=Anvil' "$T/g1.txt" || ko "1 le tableau étape -> sous-agents doit nommer l'enfant"
ok "porte : racine dédiée + sous-agent enfant acceptés, tableau des sous-agents"

# --- 2. porte : l'agent principal par défaut mène l'étape => REFUS ---
H2="$T/h2"; mkdir -p "$H2"
mkdb "$H2" <<'EOF2'
{"sessions":[{"id":"ses_root0000003","agent":"Nix/LifeOS","t":2000,"tools":[{"name":"edit","input":{"path":"ISA.md"}}]}]}
EOF2
python3 -I "$py" export --home "$H2" --out "$T/o2" --since-ms 1000 >/dev/null
python3 -I "$py" gate --meta "$T/o2/agents.json" --expect Architect --forbid "Nix/LifeOS,build" >"$T/g2.txt" 2>&1 \
  && ko "2 l'agent principal par défaut ne doit pas mener l'étape"
{ grep -q "au lieu de 'Architect'" "$T/g2.txt" && grep -q "agent interdit 'Nix/LifeOS'" "$T/g2.txt"; } \
  || ko "2 le refus doit nommer racine fautive et agent interdit"
ok "porte : agent principal par défaut refusé (fail-closed)"

# --- 3. porte : racine correcte mais enfant générique interdit => REFUS ---
H3="$T/h3"; mkdir -p "$H3"
mkdb "$H3" <<'EOF2'
{"sessions":[
 {"id":"ses_root0000004","agent":"Silas","t":2000},
 {"id":"ses_child000005","parent":"ses_root0000004","agent":"build","t":2100}
]}
EOF2
python3 -I "$py" export --home "$H3" --out "$T/o3" --since-ms 1000 >/dev/null
python3 -I "$py" gate --meta "$T/o3/agents.json" --expect Silas --forbid "Nix/LifeOS,build" >/dev/null 2>&1 \
  && ko "3 un enfant générique interdit doit faire échouer la porte"
ok "porte : enfant générique interdit refusé"

# --- 4. porte : mauvais sous-agent, base absente, aucune session, ancienne session ---
python3 -I "$py" gate --meta "$T/o1/agents.json" --expect Silas >/dev/null 2>&1 \
  && ko "4 Architect ne doit pas valider une étape confiée à Silas"
python3 -I "$py" export --home "$T/absent" --out "$T/o4" >/dev/null || ko "4 export sans base ne doit pas échouer"
python3 -I "$py" gate --meta "$T/o4/agents.json" --expect Architect >/dev/null 2>&1 \
  && ko "4 base opencode absente doit être refusée (fail-closed)"
python3 -I "$py" export --home "$H1" --out "$T/o5" --since-ms 999999999 >/dev/null
python3 -I "$py" gate --meta "$T/o5/agents.json" --expect Architect >/dev/null 2>&1 \
  && ko "4 aucune session de la tentative doit être refusée"
python3 -I "$py" gate --meta "$T/inexistant.json" --expect Architect >/dev/null 2>&1 \
  && ko "4 métadonnées absentes doivent être refusées"
ok "porte : mauvais agent, base absente, aucune session, métadonnées absentes refusés"

# --- 5. colonne agent vide : repli sur l'agent du message ---
H6="$T/h6"; mkdir -p "$H6"
mkdb "$H6" <<'EOF2'
{"sessions":[{"id":"ses_root0000006","agent":null,"msg_agent":"Max","t":2000}]}
EOF2
python3 -I "$py" export --home "$H6" --out "$T/o6" --since-ms 1000 >/dev/null
python3 -I "$py" gate --meta "$T/o6/agents.json" --expect Max >/dev/null 2>&1 \
  || ko "5 repli sur l'agent du message attendu"
ok "colonne agent vide : repli sur l'agent du message"

# --- 6. archivage : sessions principale + enfants, masqués, même en silence/échec ---
for reason in success silence timeout error quota; do
  : > "$T/marker"; sleep 1
  touch "$T/o1"/*  # fichiers d'export plus récents que le marqueur de tentative
  OC_ISA_KEY_FILE=/dev/null bash "$here/internal-logs.sh" collect \
    --dir "$T/absent-logdir" --dir "$T/o1" --since "$T/marker" --out "$T/arch" \
    --label "att-$reason" --redact "$here/redact-log.sh" --reason "$reason" >/dev/null 2>&1 \
    || ko "6 collecte en échec pour la raison $reason"
  ls "$T/arch/att-$reason"/*Anvil*.log >/dev/null 2>&1 || ko "6 journal du sous-agent enfant non archivé ($reason)"
  ls "$T/arch/att-$reason"/*Architect*.log >/dev/null 2>&1 || ko "6 journal de l'agent principal non archivé ($reason)"
  grep -q 'sous-agents (sessions principale et enfants)' "$T/arch/att-$reason/summary.log" \
    || ko "6 le résumé doit contenir la section sous-agents ($reason)"
  if grep -rqF "$TOKEN" "$T/arch/att-$reason"; then ko "6 secret en clair dans l'archive ($reason)"; fi
done
grep -qF "$TOKEN" "$T"/o1/session-*-Architect-*.log || ko "6 pré-condition : le brut contenait bien le secret"
ok "archivage : sessions principale + enfants, masquées, pour succès/silence/timeout/erreur/quota"

# --- 7. gitleaks sur l'archive (si disponible) ---
if GL=$(find_gitleaks "$T" 2>/dev/null); then
  "$GL" detect --no-git --no-banner --source "$T/arch" --redact >/dev/null 2>&1 \
    || ko "7 gitleaks détecte un secret dans l'archive des sous-agents"
  ok "gitleaks : archive des sous-agents propre"
else
  echo "SKIP 7 gitleaks indisponible dans ce poste (contrôlé en CI)"
fi

# --- 8. suivi live : nouveautés seulement, masqué, ajouté au journal en direct ---
LIVE="$T/live.log"; : > "$LIVE"
run_watch() {
  SUBAGENT_WATCH_ONCE=1 bash "$here/subagent-watch.sh" --home "$H1" --live-log "$LIVE" \
    --redact "$here/redact-log.sh" --since-ms 1000 --state-dir "$T/wstate" >"$T/w.out" 2>&1
}
mkdir -p "$T/wstate"
# état partagé entre passes : deux passes dans le même dossier d'état => on rejoue via delta direct
python3 -I "$py" delta --home "$H1" --state "$T/st.json" --since-ms 1000 > "$T/d1.txt"
python3 -I "$py" delta --home "$H1" --state "$T/st.json" --since-ms 1000 > "$T/d2.txt"
{ grep -q 'session .* agent=Architect' "$T/d1.txt" && grep -q 'agent=Anvil' "$T/d1.txt" && grep -q 'outil=task' "$T/d1.txt"; } \
  || ko "8 première passe : sessions et outils attendus"
[ ! -s "$T/d2.txt" ] || ko "8 deuxième passe sans changement doit être vide (un agent muet reste muet)"
cat > "$T/addpart.py" <<'PY'
import sqlite3, sys, json
c = sqlite3.connect(sys.argv[1] + "/.local/share/opencode/opencode.db")
c.execute("insert into part values ('prt_new','msg_ses_child000002','ses_child000002',9999,?)",
          (json.dumps({"type": "tool", "tool": "grep", "state": {"status": "completed", "input": {"q": "z"}}}),))
c.commit()
PY
python3 -I "$T/addpart.py" "$H1"
python3 -I "$py" delta --home "$H1" --state "$T/st.json" --since-ms 1000 > "$T/d3.txt"
{ [ "$(wc -l < "$T/d3.txt")" = 1 ] && grep -q 'Anvil/.* outil=grep' "$T/d3.txt"; } || ko "8 troisième passe : seulement le nouvel appel du sous-agent"
run_watch || ko "8 subagent-watch a échoué"
{ grep -q 'agent=Anvil' "$T/w.out" && grep -q 'agent=Anvil' "$LIVE"; } || ko "8 la veille doit afficher et ajouter au journal en direct"
if grep -qF "$TOKEN" "$T/w.out" "$LIVE"; then ko "8 secret affiché par le suivi live"; fi
ok "suivi live : nouveautés seulement, secrets masqués, journal en direct alimenté"

# --- 9. routage statique : chaque workflow d'étape impose son sous-agent dédié ---
python3 -I - "$root" <<'PY' || exit 1
import glob, os, sys, yaml
root = sys.argv[1]
expected = {
    "fr-plan-vera.yml": "Algorithm", "fr-plan-serena.yml": "Architect",
    "fr-build-aditi-ui.yml": "Designer", "fr-build-engineer.yml": "Engineer",
    "fr-build-anvil.yml": "Anvil", "fr-build-forge-code.yml": "Forge",
    "fr-verify-code-review.yml": "code-reviewer", "fr-verify-silas.yml": "Silas",
    "fr-verify-forge-audit.yml": "Forge", "fr-close-max.yml": "Max",
}
for name, target in expected.items():
    wf = yaml.safe_load(open(os.path.join(root, ".github/workflows", name)))
    w = next(j["with"] for j in wf["jobs"].values() if str(j.get("uses", "")).endswith("_agent-run.yml"))
    assert w.get("target_agent") == target, "%s : target_agent %r != %r" % (name, w.get("target_agent"), target)
for name in ("fr-verify-parallel.yml", "fr-max-parallel.yml"):
    wf = yaml.safe_load(open(os.path.join(root, ".github/workflows", name)))
    w = next(j["with"] for j in wf["jobs"].values() if str(j.get("uses", "")).endswith("_agent-run.yml"))
    assert str(w.get("target_agent", "")).startswith("${{") and "matrix.target_agent" in w["target_agent"], name
# tout appel à _agent-run avec un agent autre que task doit fournir target_agent
for path in sorted(glob.glob(os.path.join(root, ".github/workflows/*.yml"))):
    wf = yaml.safe_load(open(path))
    for jname, job in (wf.get("jobs") or {}).items():
        if str(job.get("uses", "")).endswith("_agent-run.yml"):
            w = job.get("with", {})
            if str(w.get("agent")) != "task":
                assert w.get("target_agent"), "%s/%s : étape sans sous-agent dédié (target_agent absent)" % (os.path.basename(path), jname)
run = open(os.path.join(root, ".github/workflows/_agent-run.yml")).read()
for needle in ("agent-trace.py\" export", "agent-trace.py\" gate", "subagent-watch.sh", "--dir \"$trace_dir\"",
               ".default_agent = $a", "porte de sous-agents"):
    assert needle in run, "câblage manquant dans _agent-run.yml : " + needle
assert run.index("agent-trace.py\" export") < run.index("internal-logs.sh\" collect \\\n                --dir \"$logdir\" --dir")
print("OK   routage statique : chaque étape a son sous-agent dédié, porte et archivage câblés")
PY
echo "agent-trace-test : OK"
