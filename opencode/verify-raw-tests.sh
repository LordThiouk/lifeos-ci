#!/usr/bin/env bash
# Porte « sortie brute des tests » et « empreinte vide » pour verify.
#
#   opencode/verify-raw-tests.sh validate-cmd <commande>
#   opencode/verify-raw-tests.sh extract-cmds --prompt <fichier>   # legacy / diagnostic
#   opencode/verify-raw-tests.sh run --cmds-file <f> --dir <arbre-scellé> --out <log>
#       [--timeout-min N] [--check-repo <dépôt-agent> --expect-head <sha>]
#       [--require-sealed-dir]
#   opencode/verify-raw-tests.sh gate --log <fichier> [--patterns <fichier>]
#   opencode/verify-raw-tests.sh empty-hash <hash>
#
# validate-cmd : liste blanche (lanceurs connus + args sûrs) ; code 0/1.
# extract-cmds : lit encore `verify-test-cmd:` (diagnostic) — run ne l'utilise plus.
# run          : lit UNIQUEMENT --cmds-file scellé (fichier+parent non writable),
#                valide chaque ligne, PATH sans dirs writable, bash -c env -i.
# gate         : PASS (code 0) ou BLOCK <raison> (code 1) selon raw-test-patterns.txt.
# empty-hash   : BLOCK (code 1) si le hash vaut le SHA-256 du contenu vide.
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# Liste blanche juste avant bash -c / à l'émission test-cmds.
# Refuse : ; & | $ ` < > ( ) newlines ; guillemets non équilibrés ;
#          chemins absolus ; segments « .. » ; options dangereuses
#          (pytest -p/-c/-o/--override-ini/--basetemp/--config-file/--confcutdir/
#           --pyargs/--inifile,
#           go -exec/-toolexec/-modfile/-C, cargo --config/--manifest-path,
#           bun --preload/-r/--require,
#           npm --prefix/--script-shell/--userconfig/--node-options/--globalconfig,
#           yarn --cwd/--rcfile, pnpm --dir/-C).
# Lanceurs : pytest | python -m pytest (+ uv run [--directory X]) ;
#            flutter|bun|npm|pnpm|yarn|cargo|go test ; args relatifs sûrs
#            (y compris go test ./...).
validate_test_cmd() {
  local cmd=$1
  local dq sq bare
  case "$cmd" in
    ''|*$'\n'*|*$'\r'*) return 1 ;;
  esac
  # Métacaractères d'injection (pas de case : > ) cassent le parseur).
  if [[ "$cmd" == *';'* || "$cmd" == *'&'* || "$cmd" == *'|'* \
     || "$cmd" == *'$'* || "$cmd" == *'`'* || "$cmd" == *'<'* \
     || "$cmd" == *'>'* || "$cmd" == *'('* || "$cmd" == *')'* ]]; then
    return 1
  fi
  dq=$(printf '%s' "$cmd" | tr -cd '"' | wc -c)
  sq=$(printf '%s' "$cmd" | tr -cd "'" | wc -c)
  [ $((dq % 2)) -eq 0 ] && [ $((sq % 2)) -eq 0 ] || return 1
  bare=$(printf '%s' "$cmd" | tr -d "\"'")
  case "$bare" in
    *[!A-Za-z0-9_./+=:@[:space:]-]*) return 1 ;;
  esac
  # Traversal : segment « .. » (pas le sous-chaîne de ./...).
  if printf '%s' "$bare" | grep -Eq '(^|[[:space:]/=])\.\.([[:space:]/=]|$)'; then
    return 1
  fi
  # Chemin absolu (token commençant par /).
  if printf '%s' "$bare" | grep -Eq '(^|[[:space:]])/'; then
    return 1
  fi
  # Options qui chargent code / config / préfixe hors dépôt.
  # -p/-c/-o : aussi collés (-pevil). --config (cargo) ≠ --config-file (pytest).
  if printf '%s' "$bare" | grep -Eq \
    '(^|[[:space:]])(-p|-c|-o|--override-ini|--basetemp|--config-file|--confcutdir|--pyargs|--inifile|-exec|-toolexec|-modfile|--config|--manifest-path|--preload|--require|--prefix|--script-shell|--userconfig|--node-options|--globalconfig|--cwd|--rcfile)([=[:space:]]|$)'; then
    return 1
  fi
  # -p/-c/-o collés (ex. -pevil) ; -r seulement pour bun ; -C/--dir pour pnpm/go.
  if printf '%s' "$bare" | grep -Eq '(^|[[:space:]])-[pco][A-Za-z0-9_]'; then
    return 1
  fi
  if printf '%s' "$bare" | grep -Eq '^bun([[:space:]]|$)' \
     && printf '%s' "$bare" | grep -Eq '(^|[[:space:]])-r([=[:space:]]|$)'; then
    return 1
  fi
  if printf '%s' "$bare" | grep -Eq '^(pnpm|go)([[:space:]]|$)' \
     && printf '%s' "$bare" | grep -Eq '(^|[[:space:]])(--dir|-C)([=[:space:]]|$)'; then
    return 1
  fi
  # --directory autorise des segments relatifs (tools/sub) ; les absolus
  # sont déjà refusés plus haut ((^|[[:space:]])/).
  if printf '%s' "$bare" | grep -Eq \
    '^(uv[[:space:]]+run([[:space:]]+--directory[[:space:]]+[A-Za-z0-9_./+-]+)?[[:space:]]+)?(pytest|python[[:space:]]+-m[[:space:]]+pytest)([[:space:]]+[A-Za-z0-9_./+=:@-]+)*$'; then
    return 0
  fi
  if printf '%s' "$bare" | grep -Eq \
    '^(flutter|bun|npm|pnpm|yarn|cargo|go)[[:space:]]+test([[:space:]]+[A-Za-z0-9_./+=:@-]+)*$'; then
    return 0
  fi
  return 1
}

# cmds-file scellé : fichier et dossier parent non inscriptibles par l'uid courant
# (chmod a-w seul est insuffisant : rm+recreate si le parent est writable).
cmds_file_is_sealed() {
  local f=$1
  local d
  [ -f "$f" ] || return 1
  d=$(dirname -- "$f")
  [ -d "$d" ] || return 1
  # -w vrai ⇒ l'uid courant peut modifier / remplacer.
  if [ -w "$f" ] || [ -w "$d" ]; then
    return 1
  fi
  return 0
}

# PATH des tests bruts : uniquement des répertoires NON inscriptibles par
# l'uid courant (+ VERIFY_RAW_TESTS_BIN scellé optionnel pour uv, etc.).
build_safe_run_path() {
  local -a cands=()
  local d out=""
  [ -n "${VERIFY_RAW_TESTS_BIN:-}" ] && cands+=("$VERIFY_RAW_TESTS_BIN")
  cands+=(/usr/local/bin /usr/bin /bin)
  for d in "${cands[@]}"; do
    [ -n "$d" ] && [ -d "$d" ] || continue
    [ -w "$d" ] && continue
    if [ -n "$out" ]; then
      out="${out}:$d"
    else
      out=$d
    fi
  done
  # Au minimum les bins système usuels (même s'ils étaient filtrés à tort).
  [ -n "$out" ] || out="/usr/bin:/bin"
  printf '%s\n' "$out"
}

cmd_validate_cmd() {
  [ "$#" -ge 1 ] || die "validate-cmd : commande manquante"
  if validate_test_cmd "$1"; then
    printf 'PASS\n'
    return 0
  fi
  printf 'BLOCK commande de test refusée (liste blanche)\n'
  return 1
}

cmd_extract_cmds() {
  local prompt=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --prompt) [ "$#" -ge 2 ] || die "--prompt sans valeur"; prompt=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "extract-cmds : option inconnue : $1" ;;
    esac
  done
  [ -n "$prompt" ] && [ -f "$prompt" ] || die "extract-cmds : prompt introuvable"
  # Diagnostic uniquement — run n'utilise plus le prompt (injection ISA / agent).
  awk '
    { sub(/\r$/, "") }
    /^[[:space:]]*verify-test-cmd:[[:space:]]*[^[:space:]]/ {
      sub(/^[[:space:]]*verify-test-cmd:[[:space:]]*/, "")
      sub(/[[:space:]]+$/, "")
      print
    }
  ' "$prompt"
}

# Append au log fichier, ou stdout seul si out=-.
emit_to_out() {
  local out=$1
  if [ "$out" = "-" ]; then
    cat
  else
    tee -a "$out"
  fi
}

# Vérifie que le dépôt agent n'a pas bougé (HEAD + working tree propre).
# Écrit BLOCK dans $1 (fichier log) et retourne 1 si refus.
assert_repo_frozen() {
  local out=$1 check_repo=$2 expect_head=$3
  local head status
  [ -d "$check_repo/.git" ] || [ -f "$check_repo/.git" ] || {
    printf 'BLOCK dépôt de contrôle sans .git\n' | emit_to_out "$out"
    return 1
  }
  # safe.directory=* : lit même si target a été chowné uid agent (porte post-R5).
  head=$(env -i PATH="${PATH:-/usr/bin:/bin}" HOME=/nonexistent \
    GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
    git -c safe.directory='*' -c core.hooksPath=/dev/null -c core.fsmonitor=false \
    --no-replace-objects -C "$check_repo" rev-parse HEAD 2>/dev/null || true)
  if [ -z "$head" ] || [ "$head" != "$expect_head" ]; then
    printf 'BLOCK HEAD a bougé (attendu %s, obtenu %s)\n' \
      "${expect_head:0:12}" "${head:0:12}" | emit_to_out "$out"
    return 1
  fi
  status=$(env -i PATH="${PATH:-/usr/bin:/bin}" HOME=/nonexistent \
    GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
    git -c safe.directory='*' -c core.hooksPath=/dev/null -c core.fsmonitor=false \
    --no-replace-objects -C "$check_repo" status --porcelain 2>/dev/null || echo DIRTY)
  if [ -n "$status" ]; then
    printf 'BLOCK working tree modifiable (git status non vide)\n' | emit_to_out "$out"
    return 1
  fi
  return 0
}

cmd_run() {
  local cmds_file="" dir="" out="" timeout_min=15
  local check_repo="" expect_head="" require_sealed_dir=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cmds-file) [ "$#" -ge 2 ] || die "--cmds-file sans valeur"; cmds_file=$2; shift 2 ;;
      --prompt)
        # Refus explicite : ne plus exécuter des cmds glissées dans le prompt / ISA.
        die "run : --prompt interdit (utiliser --cmds-file écrit par le pipeline)"
        ;;
      --dir) [ "$#" -ge 2 ] || die "--dir sans valeur"; dir=$2; shift 2 ;;
      --out) [ "$#" -ge 2 ] || die "--out sans valeur"; out=$2; shift 2 ;;
      --timeout-min) [ "$#" -ge 2 ] || die "--timeout-min sans valeur"; timeout_min=$2; shift 2 ;;
      --check-repo) [ "$#" -ge 2 ] || die "--check-repo sans valeur"; check_repo=$2; shift 2 ;;
      --expect-head) [ "$#" -ge 2 ] || die "--expect-head sans valeur"; expect_head=$2; shift 2 ;;
      --require-sealed-dir) require_sealed_dir=1; shift ;;
      -h|--help) usage ;;
      *) die "run : option inconnue : $1" ;;
    esac
  done
  [ -n "$cmds_file" ] && [ -f "$cmds_file" ] || die "run : --cmds-file introuvable"
  [ -n "$dir" ] && [ -d "$dir" ] || die "run : dossier cible introuvable"
  [ -n "$out" ] || die "run : --out requis"
  [[ "$timeout_min" =~ ^[1-9][0-9]*$ ]] || die "run : --timeout-min invalide"
  if [ -n "$check_repo" ] || [ -n "$expect_head" ]; then
    [ -n "$check_repo" ] && [ -n "$expect_head" ] \
      || die "run : --check-repo et --expect-head requis ensemble"
    [[ "$expect_head" =~ ^[a-fA-F0-9]{40,64}$ ]] || die "run : --expect-head invalide"
  fi
  # --out - : stdout seul (le pipeline peut sudo tee vers un fichier root).
  if [ "$out" != "-" ]; then
    mkdir -p "$(dirname "$out")"
    : > "$out"
  fi

  # Juste avant lecture : cmds-file + parent non writable (bloque rm+recreate).
  if ! cmds_file_is_sealed "$cmds_file"; then
    printf 'BLOCK cmds-file modifiable (fichier ou dossier parent writable)\n' | emit_to_out "$out"
    return 1
  fi

  # Dépôt agent figé : HEAD = empreinte pré-agent, working tree propre.
  if [ -n "$check_repo" ]; then
    assert_repo_frozen "$out" "$check_repo" "$expect_head" || return 1
  fi

  # Pipeline : --dir = checkout root non writable (pas la copie agent).
  if [ "$require_sealed_dir" -eq 1 ] && [ -w "$dir" ]; then
    printf 'BLOCK arbre de tests writable (exiger checkout root non modifiable)\n' \
      | emit_to_out "$out"
    return 1
  fi

  local -a cmds=()
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    [ -n "$line" ] || continue
    cmds+=("$line")
  done < "$cmds_file"
  if [ "${#cmds[@]}" -eq 0 ]; then
    printf '%s\n' '### aucune commande déclarée' | emit_to_out "$out"
    return 0
  fi

  emit() { emit_to_out "$out"; }
  local sandbox
  sandbox=$(mktemp -d)
  # PATH : uniquement bins non writable par le runner (+ VERIFY_RAW_TESTS_BIN).
  # Pas de ${HOME}/.local/bin : l'agent peut y planter un faux lanceur.
  local run_path
  run_path=$(build_safe_run_path)
  local rc_all=0 cmd rc
  for cmd in "${cmds[@]}"; do
    [ -n "$cmd" ] || continue
    printf '### verify-test-cmd: %s\n' "$cmd" | emit
    if ! validate_test_cmd "$cmd"; then
      printf 'BLOCK commande de test refusée (liste blanche)\n' | emit
      printf '### rc=1\n' | emit
      rc_all=1
      continue
    fi
    # Re-vérifier le scellement juste avant chaque exec (TOCTOU).
    if ! cmds_file_is_sealed "$cmds_file"; then
      printf 'BLOCK cmds-file devenu modifiable avant exec\n' | emit
      printf '### rc=1\n' | emit
      rc_all=1
      break
    fi
    if [ -n "$check_repo" ]; then
      assert_repo_frozen "$out" "$check_repo" "$expect_head" || {
        printf '### rc=1\n' | emit
        rc_all=1
        break
      }
    fi
    if [ "$require_sealed_dir" -eq 1 ] && [ -w "$dir" ]; then
      printf 'BLOCK arbre de tests devenu writable avant exec\n' | emit
      printf '### rc=1\n' | emit
      rc_all=1
      break
    fi
    set +e
    ( cd "$dir" && timeout --kill-after=10s "$((timeout_min * 60))s" \
        env -i \
          PATH="$run_path" \
          HOME="$sandbox" \
          TMPDIR="$sandbox" \
          UV_CACHE_DIR="$sandbox" \
          XDG_CACHE_HOME="$sandbox" \
          PYTHONDONTWRITEBYTECODE=1 \
          UV_NO_SYNC=1 \
          LANG=C.UTF-8 \
          bash -c "$cmd" ) 2>&1 | emit
    rc=${PIPESTATUS[0]}
    set -e
    printf '### rc=%s\n' "$rc" | emit
    if [ "$rc" -ne 0 ]; then
      rc_all=1
    fi
  done
  rm -rf "$sandbox"
  return "$rc_all"
}

gate_block() {
  printf 'BLOCK %s\n' "$1"
  exit 1
}

# Retourne 0 si $re correspond dans $log ; si $re a un groupe capturant (),
# le premier groupe doit être un entier > 0 (nombre de tests passés).
gate_match_ok() {
  local re=$1 log=$2 line
  if [[ "$re" != *"("* ]]; then
    grep -Eq -- "$re" "$log" 2>/dev/null
    return
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    if [[ "$line" =~ $re ]]; then
      local count=${BASH_REMATCH[1]-}
      if [[ "$count" =~ ^[0-9]+$ ]] && [ "$count" -gt 0 ]; then
        return 0
      fi
    fi
  done < "$log"
  return 1
}

cmd_gate() {
  local log="" patterns="$script_dir/raw-test-patterns.txt"
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --log) [ "$#" -ge 2 ] || die "--log sans valeur"; log=$2; shift 2 ;;
      --patterns) [ "$#" -ge 2 ] || die "--patterns sans valeur"; patterns=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "gate : option inconnue : $1" ;;
    esac
  done
  [ -n "$log" ] || die "gate : --log requis"
  [ -f "$log" ] || gate_block "fichier log absent"
  [ -s "$log" ] || gate_block "fichier log vide"
  # N5 : un log encore writable par l'uid courant peut être réécrit par un démon.
  if [ -w "$log" ]; then
    gate_block "fichier log writable (exiger log scellé root)"
  fi
  [ -f "$patterns" ] || gate_block "fichier de motifs absent"

  # Sans commande déclarée (verify-test-cmd), jamais PASS — même si le log
  # opencode (prompt / texte modèle) contient un faux « N passed ».
  if grep -Eq '^### aucune commande déclarée$' "$log" 2>/dev/null; then
    gate_block "aucune commande de test déclarée (verify-test-cmd absent)"
  fi

  local line rcval
  local saw_cmd=0
  while IFS= read -r line; do
    line=${line%$'\r'}
    case "$line" in
      '### verify-test-cmd:'*)
        saw_cmd=1
        ;;
      '### rc='*)
        rcval=${line#'### rc='}
        rcval=${rcval%%[[:space:]]*}
        case "$rcval" in
          ''|*[!0-9]*) gate_block "ligne rc non numérique : ${line:0:80}" ;;
        esac
        [ "$rcval" -eq 0 ] || gate_block "commande en échec (rc=$rcval)"
        ;;
    esac
  done < "$log"
  # La porte ne lit que la sortie brute de la commande lancée dans ce job.
  [ "$saw_cmd" -eq 1 ] || gate_block "aucune commande de test déclarée (verify-test-cmd absent)"

  local -a ok_tool=() ok_re=() fail_re=()
  local kind f2 f3 rest
  while IFS=$'\t' read -r kind f2 f3 rest; do
    kind=${kind%$'\r'}
    case "$kind" in
      ''|\#*) continue ;;
      ok)
        f2=${f2%$'\r'}
        f3=${f3%$'\r'}
        if [ -n "$f3" ]; then
          ok_tool+=("$f2")
          ok_re+=("$f3")
        else
          ok_tool+=("default")
          ok_re+=("$f2")
        fi
        ;;
      fail)
        f2=${f2%$'\r'}
        [ -n "$f2" ] && fail_re+=("$f2")
        ;;
      *) ;;
    esac
  done < "$patterns"

  local re
  for re in "${fail_re[@]:-}"; do
    [ -n "$re" ] || continue
    if grep -Eq -- "$re" "$log" 2>/dev/null; then
      gate_block "signature d'échec détectée ($re)"
    fi
  done

  local -a tools=()
  local i t u seen found_tool
  for ((i = 0; i < ${#ok_tool[@]}; i++)); do
    t=${ok_tool[$i]}
    seen=0
    for u in "${tools[@]:-}"; do
      [ "$u" = "$t" ] && { seen=1; break; }
    done
    [ "$seen" -eq 1 ] || tools+=("$t")
  done

  local all_ok=0 tool_ok
  for t in "${tools[@]:-}"; do
    [ -n "$t" ] || continue
    tool_ok=1
    found_tool=0
    for ((i = 0; i < ${#ok_tool[@]}; i++)); do
      [ "${ok_tool[$i]}" = "$t" ] || continue
      found_tool=1
      re=${ok_re[$i]}
      if ! gate_match_ok "$re" "$log"; then
        tool_ok=0
        break
      fi
    done
    if [ "$found_tool" -eq 1 ] && [ "$tool_ok" -eq 1 ]; then
      all_ok=1
      break
    fi
  done
  if [ "$all_ok" -ne 1 ]; then
    gate_block "aucune signature de succès trouvée"
  fi
  printf 'PASS\n'
}

cmd_empty_hash() {
  local hash=${1-}
  local empty_hash
  empty_hash=$(printf '' | sha256sum | awk '{print $1}')
  if [ "$hash" = "$empty_hash" ]; then
    printf 'BLOCK empreinte de feature vide (aucun fichier ni critère trouvé)\n'
    exit 1
  fi
  printf 'PASS\n'
}

main() {
  local cmd=${1-}
  [ -n "$cmd" ] || usage
  shift || true
  case "$cmd" in
    validate-cmd) cmd_validate_cmd "$@" ;;
    extract-cmds) cmd_extract_cmds "$@" ;;
    run) cmd_run "$@" ;;
    gate) cmd_gate "$@" ;;
    empty-hash) cmd_empty_hash "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
