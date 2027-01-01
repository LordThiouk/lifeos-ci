#!/usr/bin/env bash
# Vérifie le groupe de concurrence de _agent-run.yml : les verify en lecture seule
# sont parallélisables par job_name/feature, les runs d'écriture restent sérialisés
# par dépôt+branche. Évalue l'expression GitHub Actions sans réseau.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
run="$here/../.github/workflows/_agent-run.yml"
[ -f "$run" ] || { echo "FAIL fichier absent : $run" >&2; exit 1; }

python3 - "$run" <<'PY'
import re
import sys
import yaml

path = sys.argv[1]
y = yaml.safe_load(open(path))
group = y["jobs"]["run"]["concurrency"]["group"]
assert isinstance(group, str), "concurrency.group absent"
assert group.startswith("${{") and group.endswith("}}"), "groupe inattendu : %r" % group
expr = group[3:-2].strip()

TOKEN = re.compile(
    r"\s*(?:(?P<str>'(?:[^']|'')*')"
    r"|(?P<op>&&|\|\||==|!=|[(),!])"
    r"|(?P<id>[A-Za-z_][A-Za-z0-9_.]*))"
)

def tokenize(s):
    out = []
    i = 0
    while i < len(s):
        if s[i].isspace():
            i += 1
            continue
        m = TOKEN.match(s, i)
        if not m:
            raise AssertionError("token inattendu à %d : %r" % (i, s[i:]))
        if m.group("str") is not None:
            out.append(("str", m.group("str")[1:-1].replace("''", "'")))
        elif m.group("op") is not None:
            out.append((m.group("op"), m.group("op")))
        else:
            out.append(("id", m.group("id")))
        i = m.end()
    return out

def truthy(v):
    return not (v is False or v is None or v == "" or v == 0)

def to_text(v):
    if v is True:
        return "true"
    if v is False:
        return "false"
    return "" if v is None else str(v)

def resolve(name, env):
    if name == "true":
        return True
    if name == "false":
        return False
    cur = env
    for part in name.split("."):
        if not isinstance(cur, dict) or part not in cur:
            raise AssertionError("identifiant inconnu : %s" % name)
        cur = cur[part]
    return cur

class Parser:
    def __init__(self, toks, env):
        self.t = toks
        self.i = 0
        self.env = env

    def peek(self):
        return self.t[self.i][0] if self.i < len(self.t) else None

    def take(self, kind=None):
        if self.i >= len(self.t):
            raise AssertionError("expression tronquée")
        tok = self.t[self.i]
        if kind is not None and tok[0] != kind:
            raise AssertionError("attendu %s, trouvé %s" % (kind, tok[0]))
        self.i += 1
        return tok

    def parse(self):
        v = self.or_expr()
        if self.i != len(self.t):
            raise AssertionError("tokens restants : %r" % (self.t[self.i:],))
        return v

    def or_expr(self):
        v = self.and_expr()
        while self.peek() == "||":
            self.take("||")
            r = self.and_expr()
            v = v if truthy(v) else r
        return v

    def and_expr(self):
        v = self.unary()
        while self.peek() == "&&":
            self.take("&&")
            r = self.unary()
            v = r if truthy(v) else v
        return v

    def unary(self):
        if self.peek() == "!":
            self.take("!")
            return not truthy(self.unary())
        return self.primary()

    def primary(self):
        k = self.peek()
        if k == "(":
            self.take("(")
            v = self.or_expr()
            self.take(")")
            return v
        if k == "str":
            return self.take("str")[1]
        if k == "id":
            name = self.take("id")[1]
            if self.peek() == "(":
                self.take("(")
                args = []
                if self.peek() != ")":
                    args.append(self.or_expr())
                    while self.peek() == ",":
                        self.take(",")
                        args.append(self.or_expr())
                self.take(")")
                if name != "format":
                    raise AssertionError("fonction inconnue : %s" % name)
                if not args:
                    raise AssertionError("format sans argument")
                return args[0].format(*[to_text(a) for a in args[1:]])
            return resolve(name, self.env)
        raise AssertionError("primaire inattendu : %r" % (k,))

def render(read_only, job_name, feature):
    env = {
        "inputs": {
            "read_only_target": read_only,
            "target_repo": "antenly",
            "branch": "feat/x",
            "job_name": job_name,
            "feature": feature,
        }
    }
    return Parser(tokenize(expr), env).parse()

v_forge_f2 = render(True, "forge-audit-f2", "F2")
v_silas_f2 = render(True, "silas-f2", "F2")
v_forge_f21 = render(True, "forge-audit-f21", "F2.1")
for label, got in (
    ("verify forge F2", v_forge_f2),
    ("verify silas F2", v_silas_f2),
    ("verify forge F2.1", v_forge_f21),
):
    assert "antenly" in got and "feat/x" in got, "%s : dépôt/branche absents : %r" % (label, got)
assert "forge-audit-f2" in v_forge_f2 and "F2" in v_forge_f2
assert "silas-f2" in v_silas_f2 and "F2" in v_silas_f2
assert "forge-audit-f21" in v_forge_f21 and "F2.1" in v_forge_f21
assert len({v_forge_f2, v_silas_f2, v_forge_f21}) == 3, \
    "les verify parallèles partagent un groupe : %r" % [v_forge_f2, v_silas_f2, v_forge_f21]

assert render(True, "audit-a", "") != render(True, "audit-b", ""), \
    "feature vide ne doit pas fusionner les verify"

w1 = render(False, "build-engineer", "F2")
w2 = render(False, "task-fix", "")
assert w1 == w2 == "agent-antenly-feat/x", \
    "groupe d'écriture inattendu : %r / %r" % (w1, w2)
for bad in ("build-engineer", "task-fix", "F2"):
    assert bad not in w1, "le groupe d'écriture ne doit pas inclure %r" % bad

steps = [s for j in y["jobs"].values() for s in j.get("steps", [])]

def step_run(needle):
    for step in steps:
        if needle in step.get("name", ""):
            return step.get("run", "")
    raise AssertionError("step introuvable : %s" % needle)

for label, text in (
    ("chargement", step_run("Charger le cache des verdicts")),
    ("push", step_run("Pousser l'état verify")),
):
    assert 'fslug=$(printf' in text, "%s : feature absente de la clé verify/*" % label
    assert 'state_branch="verify/$slug/$fslug/$IN_AGENT"' in text, \
        "%s : clé verify/* non unique par ISA+feature+rôle" % label

for jname in ("run", "raw-tests", "finalize"):
    c = str(y["jobs"][jname]["concurrency"]["group"])
    assert "inputs.job_name" in c and "inputs.feature" in c, \
        "%s : concurrence sans job_name/feature" % jname

print("OK   concurrence _agent-run : verify par job_name/feature, écriture par dépôt+branche")
PY

echo "PASS agent-run-concurrency-test"
