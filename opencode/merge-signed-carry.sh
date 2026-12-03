#!/usr/bin/env bash
# Empêche un persist/export (y compris après `FullRunPipeline.ts step --direction retreat`)
# d'écraser fullrun-carry.json en perdant un enregistrement signé déjà présent sur la branche.
# Fusion : on réintroduit les steps pass/skipped munis d'une empreinte qui existent dans
# l'historique du fichier ; on n'écrase pas un fichier plus complet par un sous-ensemble.
#
#   merge-signed-carry.sh [--isa <chemin-isa>] <dépôt>
#   merge-signed-carry.sh install-hook [--scoped] [--isa <chemin-isa>] <dépôt>   # copie figée dans .git/hooks + pre-commit
#
# Si --isa (ou MERGE_CARRY_ISA) est fourni, seul le fullrun-carry.json du dossier de cette ISA
# est lu et éventuellement réécrit ; aucun autre fichier du dépôt n'est touché.
# Si MERGE_CARRY_SCOPED=1 (ou --scoped sur install-hook) avec ISA vide, aucun carry n'est modifié (fail-closed).
# Codes : 0 ok (rien à faire ou fusion écrite), 2 usage.
# Ne jamais afficher de secret, de signature ni de contenu d'enregistrement.
set +x
set -uo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

usage() { echo "usage: merge-signed-carry.sh [--isa <chemin-isa>] <dépôt> | install-hook [--scoped] [--isa <chemin-isa>] <dépôt>" >&2; exit 2; }

install_hook() {
  local isa_opt="${MERGE_CARRY_ISA:-}" scoped_opt="${MERGE_CARRY_SCOPED:-0}" repo="" hook
  while [ $# -gt 0 ]; do
    case "$1" in
      --isa) [ $# -ge 2 ] || usage; isa_opt="$2"; scoped_opt=1; shift 2 ;;
      --isa=*) isa_opt="${1#--isa=}"; scoped_opt=1; shift ;;
      --scoped) scoped_opt=1; shift ;;
      -*) usage ;;
      *) [ -z "$repo" ] || usage; repo="$1"; shift ;;
    esac
  done
  [ -n "$isa_opt" ] && scoped_opt=1
  [ -n "$repo" ] && [ -d "$repo/.git" ] || usage
  hook="$repo/.git/hooks"
  mkdir -p "$hook"
  cp -f "$HERE/merge-signed-carry.sh" "$hook/merge-signed-carry.sh"
  chmod 0755 "$hook/merge-signed-carry.sh"
  if [ -n "$isa_opt" ]; then
    printf '%s\n' "$isa_opt" > "$hook/merge-signed-carry.isa"
    chmod 0644 "$hook/merge-signed-carry.isa"
  else
    rm -f "$hook/merge-signed-carry.isa"
  fi
  if [ "$scoped_opt" = "1" ]; then
    printf '1\n' > "$hook/merge-signed-carry.scoped"
    chmod 0644 "$hook/merge-signed-carry.scoped"
  else
    rm -f "$hook/merge-signed-carry.scoped"
  fi
  # pre-commit : rattrape un `git commit` de l'agent (hors --no-verify / hooksPath=/dev/null).
  cat > "$hook/pre-commit" <<'HOOK'
#!/bin/sh
set +x
hook_dir=$(dirname "$0")
script="$hook_dir/merge-signed-carry.sh"
[ -x "$script" ] || exit 0
repo=$(git rev-parse --show-toplevel) || exit 0
scoped="${MERGE_CARRY_SCOPED:-0}"
if [ "$scoped" != "1" ] && [ -f "$hook_dir/merge-signed-carry.scoped" ]; then
  scoped=1
fi
if [ "$scoped" != "1" ] && { [ "${AS_ISA_SCOPED:-0}" = "1" ] || [ "${WIP_ISA_SCOPED:-0}" = "1" ]; }; then
  scoped=1
fi
isa="${MERGE_CARRY_ISA:-${OC_ISA_PATH:-${IN_ISA:-}}}"
if [ -z "$isa" ] && [ -f "$hook_dir/merge-signed-carry.isa" ]; then
  isa=$(head -n 1 "$hook_dir/merge-signed-carry.isa" 2>/dev/null || true)
fi
isa=$(printf '%s' "$isa" | tr -d '\r' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
if [ -n "$isa" ]; then
  MERGE_CARRY_SCOPED=1 "$script" --isa "$isa" "$repo" || exit 1
  norm="$isa"
  case "$norm" in
    "$repo"/*) norm="${norm#"$repo"/}" ;;
  esac
  while [ "${norm#./}" != "$norm" ]; do norm="${norm#./}"; done
  norm="${norm%/}"
  case "$norm" in
    *..*|/*) exit 0 ;;
    MEMORY/WORK/*/*/*) exit 0 ;;
    MEMORY/WORK/*/ISA.md|MEMORY/WORK/*/fullrun-carry.json)
      target="$(dirname "$norm")/fullrun-carry.json" ;;
    MEMORY/WORK/*)
      case "$norm" in
        MEMORY/WORK/*/*) exit 0 ;;
        *) target="$norm/fullrun-carry.json" ;;
      esac ;;
    *) exit 0 ;;
  esac
  if [ -n "$(git diff --name-only -- ":(literal)$target" 2>/dev/null)" ]; then
    git add -- ":(literal)$target" 2>/dev/null || true
  fi
elif [ "$scoped" = "1" ]; then
  exit 0
else
  "$script" "$repo" || exit 1
  # Si le script a réécrit un carry, l'inclure dans CE commit.
  # Chemins seulement, jamais le contenu.
  for f in $(git diff --name-only -- 'MEMORY/WORK/*/fullrun-carry.json' 2>/dev/null); do
    git add -- ":(literal)$f" 2>/dev/null || true
  done
fi
exit 0
HOOK
  chmod 0755 "$hook/pre-commit"
  echo "merge-signed-carry : hook installé"
  exit 0
}

if [ "${1:-}" = "install-hook" ]; then
  shift
  install_hook "$@"
fi

ISA_ARG="${MERGE_CARRY_ISA:-}"
SCOPED="${MERGE_CARRY_SCOPED:-0}"
REPO=""
while [ $# -gt 0 ]; do
  case "$1" in
    --isa) [ $# -ge 2 ] || usage; ISA_ARG="$2"; SCOPED=1; shift 2 ;;
    --isa=*) ISA_ARG="${1#--isa=}"; SCOPED=1; shift ;;
    -*) usage ;;
    *) [ -z "$REPO" ] || usage; REPO="$1"; shift ;;
  esac
done
[ -n "$ISA_ARG" ] && SCOPED=1
[ -n "$REPO" ] && [ -d "$REPO/.git" ] || usage
git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1 || usage

# Clé d'empreinte : chemins/env déjà utilisés par le job, jamais affichée.
key_file=""
for c in "${OC_ISA_KEY_FILE:-}" "${EXTRA_ISA_KEY_FILE:-}" "${LIVE_ISA_KEY_FILE:-}" "${WIP_ISA_KEY_FILE:-}"; do
  if [ -n "$c" ] && [ -f "$c" ] && [ -s "$c" ]; then key_file="$c"; break; fi
done
if [ -z "$key_file" ]; then
  def="${HOME:-}/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key"
  if [ -f "$def" ] && [ -s "$def" ]; then key_file="$def"; fi
fi
# Fichier temporaire si seule la variable d'environnement est posée (step de contrôle).
key_tmp=""
cleanup() { [ -n "$key_tmp" ] && rm -f "$key_tmp"; }
trap cleanup EXIT
if [ -z "$key_file" ] && [ -n "${ISA_STAMP_KEY:-}" ]; then
  key_tmp=$(mktemp)
  chmod 600 "$key_tmp"
  # shellcheck disable=SC2059
  printf '%s' "$ISA_STAMP_KEY" > "$key_tmp"
  key_file="$key_tmp"
fi

export MERGE_CARRY_REPO="$REPO"
export MERGE_CARRY_KEY="${key_file:-}"
export MERGE_CARRY_ISA="${ISA_ARG:-}"
export MERGE_CARRY_SCOPED="${SCOPED:-0}"

python3 - <<'PY'
import json, os, re, subprocess, sys
from pathlib import Path

repo = os.environ["MERGE_CARRY_REPO"]
repo_root = Path(repo).resolve()
key_path = os.environ.get("MERGE_CARRY_KEY") or ""
raw_isa = (os.environ.get("MERGE_CARRY_ISA") or "").strip()
scoped = os.environ.get("MERGE_CARRY_SCOPED") == "1" or bool(raw_isa)

ISA_RE = re.compile(r"^MEMORY/WORK/([A-Za-z0-9._-]+)(?:/(?:ISA\.md|fullrun-carry\.json))?$")

def resolve_scoped_carry():
    """Renvoie (chemin_relatif_carry, dossier_isa_résolu) ou (None, None) si hors périmètre."""
    if not raw_isa:
        return None, None
    if "\n" in raw_isa or "\r" in raw_isa or "\0" in raw_isa:
        return None, None
    rel = raw_isa
    if os.path.isabs(rel):
        try:
            rel = Path(rel).resolve().relative_to(repo_root).as_posix()
        except ValueError:
            return None, None
    while rel.startswith("./"):
        rel = rel[2:]
    rel = rel.rstrip("/")
    if ".." in rel.split("/") or rel.startswith("/"):
        return None, None
    m = ISA_RE.match(rel)
    if not m:
        return None, None
    slug = m.group(1)
    if slug in (".", ".."):
        return None, None
    carry_rel = f"MEMORY/WORK/{slug}/fullrun-carry.json"
    isa_dir = (repo_root / "MEMORY" / "WORK" / slug).resolve()
    work_root = (repo_root / "MEMORY" / "WORK").resolve()
    if isa_dir.parent != work_root:
        return None, None
    return carry_rel, isa_dir

allowed_carry, allowed_dir = (resolve_scoped_carry() if scoped else (None, None))
if scoped and not allowed_carry:
    if raw_isa:
        print("merge-signed-carry : chemin ISA hors périmètre, aucune écriture")
    sys.exit(0)

def safe_write(path, data, binary=True):
    if ".." in path.split("/") or path.startswith("/"):
        return False
    if scoped and path != allowed_carry:
        return False
    target = Path(repo, path)
    if target.is_symlink():
        return False
    target.parent.mkdir(parents=True, exist_ok=True)
    parent_resolved = target.parent.resolve()
    work_root = (repo_root / "MEMORY" / "WORK").resolve()
    if parent_resolved.parent != work_root:
        return False
    if scoped and parent_resolved != allowed_dir:
        return False
    if binary:
        target.write_bytes(data)
    else:
        target.write_text(data, encoding="utf-8")
    return True

def git(*args, raw=False):
    r = subprocess.run(["git", "-C", repo, *args], capture_output=True)
    if raw:
        return r.returncode, r.stdout
    out = r.stdout.decode("utf-8", "replace")
    return r.returncode, out

def show(rev, path):
    rc, data = git("show", f"{rev}:{path}", raw=True)
    return data if rc == 0 else None

def parse(raw):
    if not raw:
        return None
    try:
        text = raw.decode("utf-8") if isinstance(raw, (bytes, bytearray)) else raw
        d = json.loads(text)
    except Exception:
        return None
    if not isinstance(d, dict):
        return None
    payload = d.get("payload")
    if not isinstance(payload, dict) or not isinstance(payload.get("steps"), dict):
        return None
    return d

def valid_step(rec):
    if not isinstance(rec, dict):
        return False
    if rec.get("status") not in ("pass", "skipped"):
        return False
    fp = rec.get("fp")
    return isinstance(fp, str) and len(fp) >= 16

def list_paths():
    if scoped:
        return [allowed_carry] if allowed_carry else []
    paths = set()
    rc, out = git("ls-files", "-z", "--", "MEMORY/WORK/*/fullrun-carry.json")
    if rc == 0 and out:
        paths.update([p for p in out.split("\0") if p])
    # Historique récent (fichier déjà commité puis éventuellement retiré de l'index).
    rc, out = git("log", "-50", "--name-only", "--pretty=format:", "--", "MEMORY/WORK/*/fullrun-carry.json")
    if rc == 0:
        for line in out.splitlines():
            line = line.strip()
            if line.endswith("fullrun-carry.json"):
                paths.add(line)
    # Arbre de travail (export non encore suivi).
    root = Path(repo)
    mem = root / "MEMORY" / "WORK"
    if mem.is_dir():
        for p in mem.glob("*/fullrun-carry.json"):
            try:
                rel = p.relative_to(root).as_posix()
            except ValueError:
                continue
            paths.add(rel)
    return sorted(paths)

def history_revs(path):
    rc, out = git("log", "-50", "--format=%H", "--", path)
    if rc != 0 or not out.strip():
        return []
    return [l.strip() for l in out.splitlines() if l.strip()]

def collect_versions(path):
    """Plus récent d'abord : arbre de travail puis commits qui touchent le fichier."""
    versions = []  # list of (raw_bytes, parsed, source)
    wt = Path(repo, path)
    if wt.is_file() and not wt.is_symlink():
        raw = wt.read_bytes()
        versions.append((raw, parse(raw), "worktree"))
    for rev in history_revs(path):
        raw = show(rev, path)
        parsed = parse(raw) if raw else None
        if raw and parsed:
            versions.append((raw, parsed, rev[:12]))
    return versions

def step_ids(parsed):
    if not parsed:
        return set()
    return {k for k, v in parsed["payload"]["steps"].items() if valid_step(v)}

def rec_at(rec):
    """Horodatage ISO d'un enregistrement ("" si absent) : compare deux versions du même id."""
    a = rec.get("at")
    return a if isinstance(a, str) else ""

def newest_at(parsed):
    """Horodatage le plus récent du fichier : dit quelle version est le dernier état connu."""
    vals = [rec_at(rec) for rec in parsed["payload"]["steps"].values() if valid_step(rec)]
    return max(vals) if vals else ""

def is_stale_generation(candidate, current):
    """Vrai si candidate appartient à une génération antérieure déjà remplacée par current."""
    cand_newest = newest_at(candidate)
    curr_newest = newest_at(current)
    if not cand_newest or not curr_newest or cand_newest >= curr_newest:
        return False
    common = step_ids(candidate) & step_ids(current)
    if not common:
        return False
    return all(
        rec_at(candidate["payload"]["steps"][i]) < rec_at(current["payload"]["steps"][i])
        for i in common
    )

changed = 0
for path in list_paths():
    if ".." in path or path.startswith("/"):
        continue
    versions = collect_versions(path)
    if not versions:
        continue
    current_raw, current, current_src = versions[0]
    if current is None:
        # Arbre illisible : reprendre la dernière version historique bien formée.
        older = next(((r, p, s) for r, p, s in versions[1:] if p is not None), None)
        if older and safe_write(path, older[0], binary=True):
            print(f"merge-signed-carry : {path} restauré (fichier illisible, version de la branche)")
            changed += 1
        continue
    current_ids = step_ids(current)
    current_newest = newest_at(current)
    # Version historique à reprendre : soit elle possède un step valide absent du courant,
    # soit c'est un état PLUS RÉCENT du carry (même ids, empreintes/horodatages plus récents).
    # Sans ce second cas, un carry complet mais périmé (ex. restauré depuis un vieux commit)
    # masque un carry plus récent amputé : les ids sont présents, donc aucune fusion n'était
    # déclenchée et la porte lisait des empreintes d'ISA périmées.
    # À l'inverse, une génération antérieure déjà remplacée (horodatages strictement plus vieux
    # sur tous les steps communs et globalement) n'est jamais reprise : cela évite l'oscillation
    # ping-pong entre un vieux carry (ex. 23/11) et un carry re-signé plus récent.
    donor = None
    missing = set()
    for raw, parsed, src in versions[1:]:
        if is_stale_generation(parsed, current):
            continue
        ids = step_ids(parsed)
        lost = {i for i in ids if i not in current_ids}
        newer_state = newest_at(parsed) > current_newest
        if lost or newer_state:
            donor = (raw, parsed, src)
            missing = lost | {i for i in ids if i in current_ids}
            break
    if not donor:
        continue
    donor_raw, donor_parsed, donor_src = donor
    # Sous-ensemble strict : le courant n'a aucun step que le donneur n'ait pas
    # → on rétablit le fichier signé déjà présent (cas typique après retreat).
    extra = {i for i in current_ids if i not in step_ids(donor_parsed)}
    if not extra:
        if current_raw == donor_raw:
            continue
        if safe_write(path, donor_raw, binary=True):
            print(f"merge-signed-carry : {path} restauré ({len(missing)} enregistrement(s) signé(s) repris de la branche)")
            changed += 1
        continue
    # Le courant a aussi des steps nouveaux : fusion + ré-signature si la clé est là.
    # Sans clé, on refuse d'écrire un fichier à signature cassée : on conserve
    # les enregistrements déjà signés (donneur) plutôt que les perdre.
    if not key_path or not Path(key_path).is_file():
        if safe_write(path, donor_raw, binary=True):
            print(f"merge-signed-carry : {path} restauré (clé absente, enregistrements signés de la branche conservés)")
            changed += 1
        continue
    try:
        import hmac, hashlib
        key = Path(key_path).read_bytes()
        # Ré-signer comme FullRunCarry.exportCarry : HMAC-SHA256(clé, JSON compact du payload).
        payload = {
            "v": donor_parsed["payload"].get("v", 1),
            "isa": current["payload"].get("isa") or donor_parsed["payload"].get("isa"),
            "head": current["payload"].get("head") or donor_parsed["payload"].get("head") or "",
            "steps": {},
        }
        # Pour chaque id, garder l'enregistrement le plus récent (horodatage). Un id présent
        # des deux côtés ne doit jamais revenir à une version plus ancienne : c'était le cas
        # quand le courant (fichier périmé restauré) écrasait le donneur (état plus récent).
        for src_parsed in (donor_parsed, current):
            for sid, rec in src_parsed["payload"]["steps"].items():
                if not valid_step(rec):
                    continue
                sid = str(sid)
                if sid not in payload["steps"] or rec_at(rec) >= rec_at(payload["steps"][sid]):
                    payload["steps"][sid] = rec
        compact = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
        sig = hmac.new(key, compact.encode("utf-8"), hashlib.sha256).hexdigest()
        text = json.dumps({"payload": payload, "sig": sig}, ensure_ascii=False, indent=2) + "\n"
        if safe_write(path, text, binary=False):
            print(f"merge-signed-carry : {path} fusionné ({len(missing)} enregistrement(s) signé(s) repris de la branche)")
            changed += 1
    except Exception:
        if safe_write(path, donor_raw, binary=True):
            print(f"merge-signed-carry : {path} restauré (fusion impossible, version signée de la branche)")
            changed += 1

sys.exit(0)
PY
