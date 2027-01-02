#!/usr/bin/env bash
# Porte « sortie brute des tests » et « empreinte vide » pour verify.
#
#   opencode/verify-raw-tests.sh validate-cmd <commande>
#   opencode/verify-raw-tests.sh extract-cmds --prompt <fichier>
#   opencode/verify-raw-tests.sh extract-cmds --cmds-file <fichier>
#   opencode/verify-raw-tests.sh run --cmds-file <fichier> --dir <dépôt> --out <log> [--timeout-min N] [--uv-project D] [--human-only-file F]
#   opencode/verify-raw-tests.sh run --prompt <fichier> --dir <dépôt> --out <log> [--timeout-min N] [--uv-project D] [--human-only-file F]
#   opencode/verify-raw-tests.sh gate --log <fichier> [--patterns <fichier>] [--human-only-file F] [--reference <fichier>] [--reference-counts <chaine>]
#   opencode/verify-raw-tests.sh counts --log <fichier> [--format totals|ref|json]
#   opencode/verify-raw-tests.sh empty-hash <hash>
#
# validate-cmd : liste blanche stricte (lanceurs connus, options autorisées
#                par lanceur, args sûrs), code 0/1.
# extract-cmds : lignes `verify-test-cmd:` du prompt, ou une commande par ligne
#                dans --cmds-file (# et lignes vides ignorés).
# run          : exécute chaque commande avec bash -c dans --dir, env minimal (env -i),
#                sortie complète dans --out ET sur stdout, rc=1 si une commande échoue.
#                --timeout-min N : plafond par commande en minutes (défaut 45,
#                RAW_TEST_TIMEOUT_MINUTES sinon), borné au timeout du job (110).
#                Coupée au plafond (rc 124/137) : ligne « BLOCK test coupé au
#                plafond de N min » dans --out ; la porte refuse toujours.
#                validate-cmd s'applique à chaque commande, quel que soit le mode
#                (--cmds-file ou --prompt) : fail-closed sur les deux.
#                --uv-project : dossier relatif d'un projet uv de --dir, utilisé quand
#                la commande ne désigne pas elle-même un projet (dépôt à plusieurs
#                projets). Dossier invalide → échec avant toute commande.
#                --human-only-file : fichier scellé (root) PASS si tous les ISC de la
#                feature sont des preuves humaines ; sans commande, le log porte alors
#                « 0 commande — feature à preuves humaines seulement ».
# gate         : PASS (code 0) ou BLOCK <raison> (code 1) selon raw-test-patterns.txt.
#                Avec --human-only-file PASS et le marqueur humain seul : PASS explicite
#                « 0 commande — feature à preuves humaines seulement » (0 commande).
#                --reference/--reference-counts : compteurs du relecteur (fichier log/JSON
#                ou compact) ; BLOCK « tests sautés (environnement incomplet) » si une
#                commande n'a que des skips ou dépasse les skips du relecteur.
# counts       : compteurs agrégés passed/failed/skipped du log de tests bruts.
# empty-hash   : BLOCK (code 1) si le hash vaut le SHA-256 du contenu vide.
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,40p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# Source unique du validateur de commandes de test (partagé avec isa-features.sh).
# shellcheck source=test-cmd-validate.sh
# shellcheck disable=SC1091
. "$script_dir/test-cmd-validate.sh"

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
  local prompt="" cmds_file=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --prompt) [ "$#" -ge 2 ] || die "--prompt sans valeur"; prompt=$2; shift 2 ;;
      --cmds-file) [ "$#" -ge 2 ] || die "--cmds-file sans valeur"; cmds_file=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "extract-cmds : option inconnue : $1" ;;
    esac
  done
  [ -n "$prompt" ] || [ -n "$cmds_file" ] || die "extract-cmds : --prompt ou --cmds-file requis"
  [ -z "$prompt" ] || [ -z "$cmds_file" ] || die "extract-cmds : --prompt et --cmds-file exclusifs"
  if [ -n "$cmds_file" ]; then
    [ -f "$cmds_file" ] || die "extract-cmds : cmds-file introuvable"
    awk '
      { sub(/\r$/, ""); sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, "") }
      $0 == "" || /^#/ { next }
      { print }
    ' "$cmds_file"
    return 0
  fi
  [ -f "$prompt" ] || die "extract-cmds : prompt introuvable"
  awk '
    { sub(/\r$/, "") }
    /^[[:space:]]*verify-test-cmd:[[:space:]]*[^[:space:]]/ {
      sub(/^[[:space:]]*verify-test-cmd:[[:space:]]*/, "")
      sub(/[[:space:]]+$/, "")
      print
    }
  ' "$prompt"
}

# Détection générique d'un projet Python/uv dans le dépôt cible : présence de
# uv.lock ou pyproject.toml à la racine ou dans un sous-dossier (hors .git,
# .venv et node_modules).
repo_uses_uv() {
  local dir=$1 hit
  [ -d "$dir" ] || return 1
  hit=$(find "$dir" \
    \( -type d \( -name .git -o -name .venv -o -name node_modules \) -prune \) -o \
    \( -type f \( -name uv.lock -o -name pyproject.toml \) -print -quit \) \
    2>/dev/null || true)
  [ -n "$hit" ]
}

# Un .venv existant dans la cible doit être conservé (ne pas imposer un autre
# environnement virtuel, au risque de casser un dépôt déjà préparé).
repo_has_venv() {
  local dir=$1 hit
  [ -d "$dir" ] || return 1
  hit=$(find "$dir" \
    \( -type d \( -name .git -o -name node_modules \) -prune \) -o \
    \( -type d -name .venv -print -quit \) 2>/dev/null || true)
  [ -n "$hit" ]
}

# Canonicalise un chemin existant (fichier ou dossier) et vérifie strictement
# que le chemin réel reste dans <base_real> (égalité ou sous-dossier /).
# Retourne 0 et le chemin réel en sortie ; 1 si absent, lien cassé ou évasion.
uv_real_path_in_dir() {
  local base=$1 path=$2 real
  [ -n "$base" ] && [ -n "$path" ] || return 1
  real=$(realpath -e -- "$path" 2>/dev/null) || return 1
  case "$real" in
    "$base"|"$base"/*) printf '%s\n' "$real"; return 0 ;;
  esac
  return 1
}

# Canonicalise un répertoire avec cd -P et vérifie qu'il reste sous <base_real>.
uv_real_dir_in_dir() {
  local base=$1 path=$2 real
  [ -n "$base" ] && [ -n "$path" ] && [ -d "$path" ] || return 1
  real=$(cd -P -- "$path" 2>/dev/null && pwd -P) || return 1
  case "$real" in
    "$base"|"$base"/*) printf '%s\n' "$real"; return 0 ;;
  esac
  return 1
}

# Résolution générique du sous-projet uv pour une commande `uv run ...` :
# - uniquement sans pyproject.toml à la racine et sans option de projet explicite ;
# - les arguments non-option qui désignent des chemins relatifs sous $dir sont
#   remontés jusqu'au premier dossier contenant pyproject.toml ;
# - un seul sous-projet trouvé -> code 0 et chemin réel en sortie ;
# - plusieurs sous-projets distincts -> code 2 (ambigu, pas de choix silencieux) ;
# - aucun sous-projet ou lien symbolique sortant de $dir -> code 1 (fail-closed).
uv_resolve_subproject() {
  local dir_arg=$1 cmd=$2
  local dir_abs dir_real real_dir real_file proj
  dir_real=$(cd -P -- "$dir_arg" 2>/dev/null && pwd -P) || return 1
  dir_abs=$dir_real
  local -a t=() projs=() hits=() valid_hits=()
  local n i k tok rel probe p found pr seen escaped
  read -r -a t <<< "$cmd" || true
  n=${#t[@]}
  [ "${t[0]:-}" = "uv" ] && [ "${t[1]:-}" = "run" ] || return 1
  for ((k = 0; k < n; k++)); do
    t[k]=$(dequote "${t[k]}")
  done
  # Option de projet/dossier déjà explicite : ne rien surcharger.
  for ((i = 2; i < n; i++)); do
    tok=${t[i]}
    case "$tok" in
      --project|--directory|-C|--no-project|--project=*|--directory=*|--no-project=*) return 1 ;;
      -C*) return 1 ;;
    esac
  done
  for ((i = 2; i < n; i++)); do
    tok=${t[i]}
    case "$tok" in
      -*|"") continue ;;
    esac
    rel=$tok
    while [ "${rel#./}" != "$rel" ]; do rel=${rel#./}; done
    [ -n "$rel" ] && [ "$rel" != "." ] || continue
    case "$rel" in /*) continue ;; esac
    if tok_dotdot "$rel"; then continue; fi
    probe=$rel
    found=0
    while [ -n "$probe" ] && [ "$probe" != "." ]; do
      if [ -e "$dir_real/$probe" ] || [ -L "$dir_real/$probe" ]; then
        found=1
        break
      fi
      probe=$(dirname -- "$probe")
    done
    [ "$found" -eq 1 ] || continue
    p=$probe
    if [ ! -d "$dir_real/$p" ]; then p=$(dirname -- "$p"); fi
    [ -n "$p" ] && [ "$p" != "." ] || continue
    escaped=0
    while [ -n "$p" ] && [ "$p" != "." ]; do
      if ! real_dir=$(uv_real_dir_in_dir "$dir_real" "$dir_real/$p"); then
        escaped=1
        break
      fi
      if [ -e "$real_dir/pyproject.toml" ] || [ -L "$real_dir/pyproject.toml" ]; then
        if ! real_file=$(uv_real_path_in_dir "$dir_real" "$real_dir/pyproject.toml"); then
          escaped=1
          break
        fi
        if [ -f "$real_file" ]; then
          proj=${real_dir#"$dir_real"}
          proj=${proj#/}
          if [ -n "$proj" ]; then
            seen=0
            for pr in "${projs[@]:-}"; do
              if [ "$pr" = "$proj" ]; then seen=1; fi
            done
            if [ "$seen" -eq 0 ]; then projs+=("$proj"); fi
          fi
          break
        fi
      fi
      p=$(dirname -- "$p")
    done
    [ "$escaped" -eq 0 ] || continue
  done
  if [ "${#projs[@]}" -eq 1 ]; then
    printf '%s/%s\n' "$dir_real" "${projs[0]}"
    return 0
  fi
  if [ "${#projs[@]}" -gt 1 ]; then
    return 2
  fi
  mapfile -t hits < <(find "$dir_real" \
    \( -type d \( -name .git -o -name .venv -o -name node_modules \) -prune \) -o \
    \( -type f -name pyproject.toml -print \) 2>/dev/null || true)
  for p in "${hits[@]:-}"; do
    [ -n "$p" ] || continue
    real_file=$(uv_real_path_in_dir "$dir_real" "$p") || continue
    [ -f "$real_file" ] || continue
    real_dir=$(uv_real_dir_in_dir "$dir_real" "$(dirname -- "$p")") || continue
    proj=${real_dir#"$dir_real"}
    proj=${proj#/}
    [ -n "$proj" ] || continue
    seen=0
    for pr in "${valid_hits[@]:-}"; do
      if [ "$pr" = "$proj" ]; then seen=1; fi
    done
    if [ "$seen" -eq 0 ]; then valid_hits+=("$proj"); fi
  done
  if [ "${#valid_hits[@]}" -eq 1 ]; then
    printf '%s/%s\n' "$dir_real" "${valid_hits[0]}"
    return 0
  fi
  if [ "${#valid_hits[@]}" -gt 1 ]; then
    return 2
  fi
  return 1
}

# Résolution des options explicites de projet uv (--directory, -C, --project) :
# - canonicalise chaque chemin cible et exige qu'il reste sous $dir_real ;
# - refuse (code 2, fail-closed) un chemin absent, un lien symbolique sortant
#   ou un pyproject.toml ciblé pointant hors de $dir_real ;
# - code 0 et dossier projet réel en sortie si une option explicite valide existe ;
# - code 1 si aucune option de projet explicite n'est présente.
uv_resolve_explicit_project() {
  local dir_arg=$1 cmd=$2
  local dir_real tok val candidate real_proj real_py last="" explicit=0
  dir_real=$(cd -P -- "$dir_arg" 2>/dev/null && pwd -P) || return 1
  local -a t=()
  local n i k
  read -r -a t <<< "$cmd" || true
  n=${#t[@]}
  [ "${t[0]:-}" = "uv" ] && [ "${t[1]:-}" = "run" ] || return 1
  for ((k = 0; k < n; k++)); do
    t[k]=$(dequote "${t[k]}")
  done
  for ((i = 2; i < n; i++)); do
    tok=${t[i]}
    val=""
    case "$tok" in
      --directory|--project|-C)
        if [ "$((i + 1))" -lt "$n" ]; then
          val=${t[i+1]}
          i=$((i + 1))
        else
          return 2
        fi
        ;;
      --directory=*|--project=*|-C=*)
        val=${tok#*=}
        ;;
      *) continue ;;
    esac
    [ -n "$val" ] || return 2
    explicit=1
    case "$val" in
      /*) candidate=$val ;;
      *) candidate="$dir_real/$val" ;;
    esac
    if ! real_proj=$(uv_real_dir_in_dir "$dir_real" "$candidate"); then
      return 2
    fi
    if [ -e "$real_proj/pyproject.toml" ] || [ -L "$real_proj/pyproject.toml" ]; then
      if ! real_py=$(uv_real_path_in_dir "$dir_real" "$real_proj/pyproject.toml"); then
        return 2
      fi
      [ -f "$real_py" ] || return 2
    fi
    last=$real_proj
  done
  [ "$explicit" -eq 1 ] || return 1
  printf '%s\n' "$last"
}

# Empreinte courte et déterministe d'un chemin projet (isolation des venv).
uv_project_hash() {
  printf '%s' "$1" | sha256sum | awk '{print substr($1, 1, 12)}'
}

# Projet uv déclaré par l'appelant : relatif, sans « .. », réellement sous la cible.
uv_declared_project() {
  local dir_real real
  [[ "$2" =~ ^[A-Za-z0-9._][A-Za-z0-9._/-]*$ ]] || return 1
  if tok_dotdot "$2"; then return 1; fi
  dir_real=$(cd -P -- "$1" 2>/dev/null && pwd -P) || return 1
  real=$(uv_real_dir_in_dir "$dir_real" "$dir_real/$2") || return 1
  uv_real_path_in_dir "$dir_real" "$real/pyproject.toml" >/dev/null 2>&1 || return 1
  [ -f "$real/pyproject.toml" ] || return 1
  printf '%s\n' "$real"
}

cmd_run() {
  local prompt="" cmds_file="" dir="" out="" uv_project="" human_only_file=""
  local timeout_min=${RAW_TEST_TIMEOUT_MINUTES:-45}
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --prompt) [ "$#" -ge 2 ] || die "--prompt sans valeur"; prompt=$2; shift 2 ;;
      --cmds-file) [ "$#" -ge 2 ] || die "--cmds-file sans valeur"; cmds_file=$2; shift 2 ;;
      --dir) [ "$#" -ge 2 ] || die "--dir sans valeur"; dir=$2; shift 2 ;;
      --out) [ "$#" -ge 2 ] || die "--out sans valeur"; out=$2; shift 2 ;;
      --timeout-min) [ "$#" -ge 2 ] || die "--timeout-min sans valeur"; timeout_min=$2; shift 2 ;;
      --uv-project) [ "$#" -ge 2 ] || die "--uv-project sans valeur"; uv_project=$2; shift 2 ;;
      --human-only-file) [ "$#" -ge 2 ] || die "--human-only-file sans valeur"; human_only_file=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "run : option inconnue : $1" ;;
    esac
  done
  [ -n "$prompt" ] || [ -n "$cmds_file" ] || die "run : --cmds-file ou --prompt requis"
  [ -z "$prompt" ] || [ -z "$cmds_file" ] || die "run : --prompt et --cmds-file exclusifs"
  local strict=0
  if [ -n "$cmds_file" ]; then
    strict=1
    [ -f "$cmds_file" ] || die "run : cmds-file introuvable"
  else
    [ -f "$prompt" ] || die "run : prompt introuvable"
  fi
  [ -n "$dir" ] && [ -d "$dir" ] || die "run : dossier cible introuvable"
  [ -n "$out" ] || die "run : --out requis"
  # Plafond par commande : positif, borné au timeout du job (110 min dans _agent-run).
  [[ "$timeout_min" =~ ^[1-9][0-9]*$ ]] && [ "$timeout_min" -le 110 ] \
    || die "run : --timeout-min invalide (entier 1 à 110, timeout du job) : $timeout_min"
  # Crochet de test : durée réelle en secondes (les tests n'attendent pas des minutes).
  local timeout_dur=$((timeout_min * 60))
  if [ -n "${VERIFY_RAW_TEST_TIMEOUT_SECONDS:-}" ]; then
    [[ "$VERIFY_RAW_TEST_TIMEOUT_SECONDS" =~ ^[1-9][0-9]*$ ]] && [ "$VERIFY_RAW_TEST_TIMEOUT_SECONDS" -le 6600 ] \
      || die "run : VERIFY_RAW_TEST_TIMEOUT_SECONDS invalide"
    timeout_dur=$VERIFY_RAW_TEST_TIMEOUT_SECONDS
  fi
  local uv_project_real=""
  if [ -n "$uv_project" ]; then
    uv_project_real=$(uv_declared_project "$dir" "$uv_project") \
      || die "run : --uv-project invalide (dossier relatif de la cible contenant pyproject.toml attendu)"
  fi
  mkdir -p "$(dirname "$out")"
  : > "$out"

  local -a cmds=()
  if [ "$strict" -eq 1 ]; then
    mapfile -t cmds < <(cmd_extract_cmds --cmds-file "$cmds_file")
  else
    mapfile -t cmds < <(cmd_extract_cmds --prompt "$prompt")
  fi
  if [ "${#cmds[@]}" -eq 0 ]; then
    if [ -n "$human_only_file" ] && [ -f "$human_only_file" ] \
      && [ "$(head -n1 "$human_only_file" | tr -d '\r')" = "PASS" ]; then
      printf '%s\n' '### 0 commande — feature à preuves humaines seulement' | tee -a "$out"
    else
      printf '%s\n' '### aucune commande déclarée' | tee -a "$out"
    fi
    return 0
  fi

  local sandbox
  sandbox=$(mktemp -d)
  local dir_abs
  dir_abs=$(cd "$dir" && pwd -P)
  # /usr/local/bin est conservé : uv y est installé (épinglé, root-owned) par le runner.
  local run_path="/usr/local/bin:/usr/bin:/bin"
  if [ -n "${VERIFY_RAW_TESTS_BIN:-}" ] && [ -d "$VERIFY_RAW_TESTS_BIN" ]; then
    run_path="$VERIFY_RAW_TESTS_BIN:$run_path"
  fi
  local uv_repo=0 has_venv=0 root_pyproject=0
  if repo_uses_uv "$dir"; then uv_repo=1; fi
  if repo_has_venv "$dir"; then has_venv=1; fi
  if uv_real_path_in_dir "$dir_abs" "$dir_abs/pyproject.toml" >/dev/null 2>&1 \
    && [ -f "$dir_abs/pyproject.toml" ]; then
    root_pyproject=1
  fi
  local any_uv=$uv_repo c
  for c in "${cmds[@]:-}"; do
    [ -n "$c" ] || continue
    if [[ "$c" =~ (^|[[:space:]])uv([[:space:]]|$) ]]; then any_uv=1; fi
  done
  local uv_lock_snap="$sandbox/uv-locks.before"
  : > "$uv_lock_snap"
  if [ "$any_uv" -eq 1 ]; then
    ( cd "$dir" && find . \
      \( -type d \( -name .git -o -name .venv -o -name node_modules \) -prune \) -o \
      \( -type f -name uv.lock -print \) 2>/dev/null \
      | sed 's|^\./||' | sort > "$uv_lock_snap" ) || true
  fi
  local rc_all=0 cmd rc
  for cmd in "${cmds[@]}"; do
    [ -n "$cmd" ] || continue
    printf '### verify-test-cmd: %s\n' "$cmd" | tee -a "$out"
    # Version de ffmpeg vue par les tests (même PATH qu'eux), écrite dans la preuve.
    local ffv
    ffv=$(PATH="$run_path" bash -c 'command -v ffmpeg >/dev/null 2>&1 && ffmpeg -version 2>/dev/null | head -1' || true)
    [ -z "$ffv" ] || printf '### ffmpeg: %s\n' "$ffv" | tee -a "$out"
    if ! validate_test_cmd "$cmd"; then
      printf '%s\n' 'BLOCK commande de test refusée (liste blanche)' | tee -a "$out"
      printf '%s\n' '### rc=1' | tee -a "$out"
      rc_all=1
      continue
    fi
    local cmd_uses_uv=0
    if [[ "$cmd" =~ (^|[[:space:]])uv([[:space:]]|$) ]]; then
      cmd_uses_uv=1
    fi
    local -a env_args=(
      PATH="$run_path"
      HOME="$sandbox"
      TMPDIR="$sandbox"
      LANG=C.UTF-8
    )
    # Corpus téléchargé avant l'agent (chemin non secret) : visible des probes réelles de verify.
    if [ -n "${CORPUS_DIR:-}" ] && [ -d "$CORPUS_DIR" ]; then
      env_args+=("CORPUS_DIR=$CORPUS_DIR")
    fi
    local explicit_status=0 explicit_proj="" explicit_real=""
    if [ "$cmd_uses_uv" -eq 1 ]; then
      explicit_proj=$(uv_resolve_explicit_project "$dir_abs" "$cmd") || explicit_status=$?
    fi
    if [ "$explicit_status" -eq 2 ]; then
      printf '%s\n' 'BLOCK uv: option de projet explicite hors du dépôt cible' | tee -a "$out"
      printf '%s\n' '### rc=1' | tee -a "$out"
      rc_all=1
      continue
    fi
    if [ "$uv_repo" -eq 1 ] || [ "$cmd_uses_uv" -eq 1 ]; then
      # Cache uv hors de la cible ; l'environnement du projet est créé dans le
      # bac à sable temporaire et non dans la cible.
      env_args+=("UV_CACHE_DIR=$sandbox/uv-cache")
      local proj_dir="" proj_status=0 proj_real="" lock_real=""
      if [ "$explicit_status" -eq 0 ] && [ -n "$explicit_proj" ]; then
        proj_dir=$explicit_proj
        explicit_real=$explicit_proj
      elif [ "$cmd_uses_uv" -eq 1 ] && [ "$root_pyproject" -eq 0 ]; then
        proj_dir=$(uv_resolve_subproject "$dir_abs" "$cmd") || proj_status=$?
        if [ "$proj_status" -eq 2 ] && [ -z "$uv_project_real" ]; then
          printf '%s\n' '### uv: plusieurs sous-projets possibles, aucun projet imposé' | tee -a "$out"
          proj_dir=""
        elif [ -n "$proj_dir" ]; then
          if proj_real=$(uv_real_dir_in_dir "$dir_abs" "$proj_dir"); then
            proj_dir=$proj_real
          else
            proj_dir=""
          fi
        fi
      fi
      # Projet déclaré : seulement si la commande n'en désigne aucun.
      if [ -z "$proj_dir" ] && [ "$explicit_status" -ne 0 ] \
        && [ "$cmd_uses_uv" -eq 1 ] && [ -n "$uv_project_real" ]; then
        proj_dir=$uv_project_real
        printf '### uv: projet déclaré %s\n' "$uv_project" | tee -a "$out"
      fi
      if [ -n "$proj_dir" ]; then
        if [ -z "$explicit_real" ]; then
          env_args+=("UV_PROJECT=$proj_dir")
        fi
        local venv_inside=0
        if [ -e "$proj_dir/.venv" ] || [ -L "$proj_dir/.venv" ]; then
          if uv_real_dir_in_dir "$dir_abs" "$proj_dir/.venv" >/dev/null 2>&1; then
            venv_inside=1
          fi
        fi
        if [ "$venv_inside" -eq 0 ]; then
          local rel_proj=${proj_dir#"$dir_abs"}
          rel_proj=${rel_proj#/}
          env_args+=("UV_PROJECT_ENVIRONMENT=$sandbox/uv-venv-$(uv_project_hash "$rel_proj")")
          # Un uv.lock déjà présent (réel sous la cible) est respecté sans être réécrit.
          if lock_real=$(uv_real_path_in_dir "$dir_abs" "$proj_dir/uv.lock") \
            && [ -f "$lock_real" ]; then
            env_args+=("UV_FROZEN=1")
          fi
        fi
      elif [ "$has_venv" -eq 0 ] && [ "$proj_status" -ne 2 ]; then
        env_args+=("UV_PROJECT_ENVIRONMENT=$sandbox/uv-venv")
        # Un uv.lock déjà présent est respecté sans être réécrit.
        if [ -s "$uv_lock_snap" ]; then
          env_args+=("UV_FROZEN=1")
        fi
      fi
    fi
    set +e
    ( cd "$dir" && timeout --kill-after=10s "${timeout_dur}s" \
        env -i \
          "${env_args[@]}" \
          bash -c "$cmd" ) 2>&1 | tee -a "$out"
    rc=${PIPESTATUS[0]}
    set -e
    # 124 = délai timeout expiré ; 137 = --kill-after a dû tuer après le délai.
    if [ "$rc" -eq 124 ] || [ "$rc" -eq 137 ]; then
      printf 'BLOCK test coupé au plafond de %s min (rc=%s)\n' "$timeout_min" "$rc" | tee -a "$out"
    fi
    printf '### rc=%s\n' "$rc" | tee -a "$out"
    if [ "$rc" -ne 0 ]; then
      rc_all=1
    fi
  done
  if [ "$any_uv" -eq 1 ]; then
    # Ne pas laisser un uv.lock nouvellement résolu salir la cible (verify est
    # en lecture seule) : seuls les lockfiles absents avant le run sont retirés.
    while IFS= read -r rel; do
      [ -n "$rel" ] || continue
      case "$rel" in /*|*..*) continue ;; esac
      grep -qxF -- "$rel" "$uv_lock_snap" \
        || rm -f -- "$dir/$rel"
    done < <( cd "$dir" && find . \
      \( -type d \( -name .git -o -name .venv -o -name node_modules \) -prune \) -o \
      \( -type f -name uv.lock -print \) 2>/dev/null | sed 's|^\./||' )
  fi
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
  local log="" patterns="$script_dir/raw-test-patterns.txt" human_only_file=""
  local reference="" reference_counts=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --log) [ "$#" -ge 2 ] || die "--log sans valeur"; log=$2; shift 2 ;;
      --patterns) [ "$#" -ge 2 ] || die "--patterns sans valeur"; patterns=$2; shift 2 ;;
      --human-only-file) [ "$#" -ge 2 ] || die "--human-only-file sans valeur"; human_only_file=$2; shift 2 ;;
      --reference) [ "$#" -ge 2 ] || die "--reference sans valeur"; reference=$2; shift 2 ;;
      --reference-counts) [ "$#" -ge 2 ] || die "--reference-counts sans valeur"; reference_counts=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "gate : option inconnue : $1" ;;
    esac
  done
  [ -n "$log" ] || die "gate : --log requis"
  [ -f "$log" ] || gate_block "aucune commande de test comptée (cause: sortie absente)"
  [ -s "$log" ] || gate_block "aucune commande de test comptée (cause: sortie vide)"
  [ -f "$patterns" ] || gate_block "fichier de motifs absent"

  # Tests sautés : une commande sans aucun test passé (uniquement des skips) ou
  # qui saute plus de tests que le relecteur pour la même commande trahit un
  # environnement incomplet dans le job des tests bruts.
  if [ -n "$reference" ] && [ ! -f "$reference" ]; then
    gate_block "référence de compteurs du relecteur absente"
  fi
  if [ -n "$reference" ] || [ -n "$reference_counts" ]; then
    local skip_args=(check-skips --log "$log")
    [ -z "$reference" ] || skip_args+=(--reference "$reference")
    [ -z "$reference_counts" ] || skip_args+=(--reference-counts "$reference_counts")
    if ! python3 -I "$script_dir/raw-test-counts.py" "${skip_args[@]}" >/dev/null 2>&1; then
      gate_block "tests sautés (environnement incomplet)"
    fi
  else
    local only_skip
    only_skip=$(python3 -I "$script_dir/raw-test-counts.py" check-skips --log "$log" 2>/dev/null) || true
    if [ -n "$only_skip" ]; then
      gate_block "tests sautés (environnement incomplet)"
    fi
  fi

  # Sans commande déclarée (verify-test-cmd), jamais PASS — même si le log
  # opencode (prompt / texte modèle) contient un faux « N passed ».
  if grep -Eq '^### aucune commande déclarée$' "$log" 2>/dev/null; then
    gate_block "aucune commande de test comptée — cause: commande non extraite (aucune commande de test déclarée (verify-test-cmd absent))"
  fi

  # Feature à preuves humaines seulement : le marqueur n'est accepté que si le
  # fichier scellé (root, hors agent) confirme que TOUS les ISC sont humains.
  if grep -Fxq '### 0 commande — feature à preuves humaines seulement' "$log" 2>/dev/null; then
    if [ -n "$human_only_file" ] && [ -f "$human_only_file" ] \
      && [ "$(head -n1 "$human_only_file" | tr -d '\r')" = "PASS" ]; then
      printf 'PASS 0 commande — feature à preuves humaines seulement\n'
      return 0
    fi
    gate_block "aucune commande de test comptée — cause: feature à preuves humaines seulement non scellée (verify-test-cmd absent)"
  fi

  # Test coupé au plafond : BLOCK explicite, jamais PASS (même si une sortie
  # de succès traîne dans le log).
  local cut_line cut_min
  cut_line=$(grep -E '^BLOCK test coupé au plafond de [0-9]+ min' "$log" 2>/dev/null | head -n 1 || true)
  if [ -n "$cut_line" ]; then
    cut_min=$(printf '%s' "$cut_line" | sed -E 's/^BLOCK test coupé au plafond de ([0-9]+) min.*/\1/')
    gate_block "test coupé au plafond de ${cut_min} min (cause: coupure)"
  fi

  local line rcval
  local saw_cmd=0 counted=0
  while IFS= read -r line; do
    line=${line%$'\r'}
    case "$line" in
      '### verify-test-cmd:'*)
        saw_cmd=1
        ;;
      '### rc='*)
        counted=$((counted + 1))
        rcval=${line#'### rc='}
        rcval=${rcval%%[[:space:]]*}
        case "$rcval" in
          ''|*[!0-9]*) gate_block "ligne rc non numérique : ${line:0:80}" ;;
        esac
        # rc 124/137 sans ligne BLOCK (log ancien/artisanal) : coupure quand même.
        if [ "$rcval" -eq 124 ] || [ "$rcval" -eq 137 ]; then
          gate_block "test coupé au plafond (rc=$rcval, cause: coupure)"
        fi
        [ "$rcval" -eq 0 ] || gate_block "commande en échec (rc=$rcval)"
        ;;
    esac
  done < "$log"
  # La porte ne lit que la sortie brute de la commande lancée dans ce job.
  [ "$saw_cmd" -eq 1 ] || gate_block "aucune commande de test comptée — cause: commande non extraite (aucune commande de test déclarée (verify-test-cmd absent))"
  # Zéro commande terminée (aucun code retour) : jamais PASS, cause explicite.
  if [ "$counted" -eq 0 ]; then
    if grep -Eq '^BLOCK test coupé au plafond de [0-9]+ min' "$log" 2>/dev/null; then
      gate_block "aucune commande de test comptée — cause: coupure avant code retour"
    fi
    gate_block "aucune commande de test comptée — cause: sortie vide ou commande interrompue avant son code retour"
  fi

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

  # cargo imprime un résultat par binaire de test : « 0 passed » y désigne un binaire
  # filtré, pas un échec. Chaque commande cargo doit en revanche exécuter un test ;
  # ses lignes à zéro sont ensuite ignorées par les signatures d'échec.
  local scanned
  scanned=$(mktemp) || gate_block "fichier temporaire impossible"
  if ! awk '
    function close_block() { if (cargo && !ran) empty = 1; cargo = 0 }
    /^### verify-test-cmd: / {
      close_block()
      cargo = ($0 ~ /^### verify-test-cmd: cargo ([^ ]+ )*test( |\r?$)/); ran = 0
    }
    cargo && /^test result: ok\. [1-9][0-9]* passed;/ { ran = 1 }
    /^### rc=/ { close_block() }
    cargo && /^test result: ok\. 0 passed; 0 failed;/ { next }
    { print }
    END { close_block(); exit empty }
  ' "$log" > "$scanned"; then
    rm -f "$scanned"
    gate_block "commande cargo sans aucun test exécuté"
  fi

  local re
  for re in "${fail_re[@]:-}"; do
    [ -n "$re" ] || continue
    if grep -Eq -- "$re" "$scanned" 2>/dev/null; then
      rm -f "$scanned"
      gate_block "signature d'échec détectée ($re)"
    fi
  done

  rm -f "$scanned"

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

cmd_counts() {
  local log="" format="totals"
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --log) [ "$#" -ge 2 ] || die "--log sans valeur"; log=$2; shift 2 ;;
      --format) [ "$#" -ge 2 ] || die "--format sans valeur"; format=$2; shift 2 ;;
      -h|--help) usage ;;
      *) die "counts : option inconnue : $1" ;;
    esac
  done
  [ -n "$log" ] || die "counts : --log requis"
  [ -f "$log" ] || die "counts : log introuvable"
  case "$format" in
    totals|ref) python3 -I "$script_dir/raw-test-counts.py" "$format" --log "$log" ;;
    json) python3 -I "$script_dir/raw-test-counts.py" ref --log "$log" ;;
    *) die "counts : format inconnu : $format" ;;
  esac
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
    counts) cmd_counts "$@" ;;
    empty-hash) cmd_empty_hash "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
