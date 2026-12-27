#!/usr/bin/env bash
# Source unique du validateur de commandes de test.
#
# Un seul fichier partagé par opencode/verify-raw-tests.sh
# (validate-cmd / run) et opencode/isa-features.sh (test-cmds) :
# toute commande de test passée par l'un passe par l'autre.
#
# Règles (analyse token par token, après découpage et déquotage) :
# - refuse les constructions shell non sûres ( ; & | $ ` < > ( ) ),
#   des guillemets non équilibrés et des caractères hors jeu ;
# - refuse tout chemin absolu et tout segment de chemin « .. » (le motif
#   Go « ./... » reste autorisé), y compris dans une valeur d'option ;
# - la commande doit commencer par un lanceur de test connu ;
# - seules les options explicitement autorisées par lanceur sont acceptées,
#   y compris sous forme déquotée (-pfoo, --opt="/tmp") ; les valeurs
#   d'option doivent être sûres (ni absolues, ni segment « .. ») ;
# - « uv run [--directory <d>| -C <d>] [--project <p>] [--no-project] » :
#   les valeurs de --directory, -C et --project sont validées.

# tok_abs <token> : retourne 0 si le token contient un chemin absolu
# (début de token, « =/ » ou option courte avec valeur collée).
tok_abs() {
  local t=$1
  case "$t" in
    /*) return 0 ;;
    *=/) return 0 ;;
    -[a-zA-Z]/*) return 0 ;;
  esac
  return 1
}

# tok_dotdot <token> : retourne 0 si un segment de chemin vaut exactement « .. ».
# Autorise « ... » (motif Go ./... ou ./pkg/...), bloque .., ../x, x/../y.
tok_dotdot() {
  local t=$1 seg
  local -a parts=()
  local IFS='/'
  read -r -a parts <<< "$t" || true
  for seg in "${parts[@]}"; do
    if [ "$seg" = ".." ]; then
      return 0
    fi
  done
  return 1
}

# dequote <token> : retire les guillemets simples et doubles d'un token.
dequote() {
  local t=$1
  t=${t//\"/}
  t=${t//\'/}
  printf '%s' "$t"
}

# opt_allowed <policy> <name> : affiche none|value, retourne 1 si inconnue.
opt_allowed() {
  local policy=$1 name=$2
  case "$policy" in
    pytest)
      case "$name" in
        --no-header) printf 'none'; return 0 ;;
        --maxfail|--tb) printf 'value'; return 0 ;;
      esac ;;
    cargo)
      case "$name" in
        --all|--workspace|--release|--lib|--bins|--tests|--doc|--no-fail-fast)
          printf 'none'; return 0 ;;
        --package|--manifest-path) printf 'value'; return 0 ;;
      esac ;;
    js)
      case "$name" in
        --coverage|--bail|--verbose|--run) printf 'none'; return 0 ;;
      esac ;;
    flutter)
      case "$name" in
        --coverage) printf 'none'; return 0 ;;
        --reporter|--name|--plain-name) printf 'value'; return 0 ;;
      esac ;;
    phpunit)
      case "$name" in
        --stop-on-failure|--testdox) printf 'none'; return 0 ;;
        --filter|--testsuite) printf 'value'; return 0 ;;
      esac ;;
  esac
  return 1
}

# short_opt_allowed <policy> <name> : affiche none|value, 1 si inconnue.
short_opt_allowed() {
  local policy=$1 name=$2
  case "$policy" in
    pytest)
      case "$name" in
        -v|-vv|-q|-s|-x) printf 'none'; return 0 ;;
        -k|-m) printf 'value'; return 0 ;;
      esac ;;
    cargo)
      case "$name" in
        -p) printf 'value'; return 0 ;;
      esac ;;
    go)
      case "$name" in
        -v|-race|-short) printf 'none'; return 0 ;;
        -count|-run|-timeout) printf 'value'; return 0 ;;
      esac ;;
    js)
      case "$name" in
        -t) printf 'value'; return 0 ;;
      esac ;;
  esac
  return 1
}

# check_value <val> : retourne 0 si la valeur d'option est sûre.
check_value() {
  local v=$1
  [ -n "$v" ] || return 1
  if tok_abs "$v" || tok_dotdot "$v"; then
    return 1
  fi
  return 0
}

# validate_test_cmd <cmd> : retourne 0 si la commande est sûre, 1 sinon.
validate_test_cmd() {
  local cmd=${1-} dq sq bare tok val name mode has_eq
  local -a t=()
  local n i k policy
  case "$cmd" in
    ''|*$'\n'*|*$'\r'*) return 1 ;;
  esac
  # shellcheck disable=SC2016
  if [[ "$cmd" == *';'* || "$cmd" == *'&'* || "$cmd" == *'|'* \
     || "$cmd" == *'$'* || "$cmd" == *'`'* || "$cmd" == *'<'* \
     || "$cmd" == *'>'* || "$cmd" == *'('* || "$cmd" == *')'* ]]; then
    return 1
  fi
  dq=$(printf '%s' "$cmd" | tr -cd '"' | wc -c)
  sq=$(printf '%s' "$cmd" | tr -cd "'" | wc -c)
  if [ $((dq % 2)) -ne 0 ] || [ $((sq % 2)) -ne 0 ]; then
    return 1
  fi
  bare=$(printf '%s' "$cmd" | tr -d "\"'")
  case "$bare" in
    *[!A-Za-z0-9_./+=:@[:space:]-]*) return 1 ;;
  esac
  read -r -a t <<< "$cmd" || true
  n=${#t[@]}
  if [ "$n" -lt 1 ]; then
    return 1
  fi
  for ((k = 0; k < n; k++)); do
    t[k]=$(dequote "${t[k]}")
  done
  i=0
  policy=""
  # Préfixe optionnel « uv run [--directory <d>| -C <d>] [--project <p>] [--no-project] ».
  if [ "${t[0]}" = "uv" ] && [ "${t[1]:-}" = "run" ]; then
    i=2
    while [ "$i" -lt "$n" ]; do
      case "${t[i]}" in
        --directory|--project|-C)
          if [ "$((i + 1))" -lt "$n" ]; then
            val=${t[i+1]}
            if ! check_value "$val"; then
              return 1
            fi
            i=$((i + 2))
          else
            return 1
          fi
          ;;
        --directory=*|--project=*|-C=*)
          val=${t[i]#*=}
          if ! check_value "$val"; then
            return 1
          fi
          i=$((i + 1))
          ;;
        --no-project)
          i=$((i + 1))
          ;;
        *)
          break
          ;;
      esac
    done
  fi
  # Détection du lanceur (nombre de tokens du lanceur) et fin de la partie
  # lanceur ; policy détermine les options autorisées.
  case "${t[i]:-}" in
    pytest)
      policy="pytest"; i=$((i + 1)) ;;
    phpunit|./vendor/bin/phpunit|vendor/bin/phpunit)
      policy="phpunit"; i=$((i + 1)) ;;
    vitest|jest)
      policy="js"; i=$((i + 1)) ;;
    python|python3)
      if [ "${t[i+1]:-}" != "-m" ] || [ "${t[i+2]:-}" != "pytest" ]; then
        return 1
      fi
      policy="pytest"; i=$((i + 3)) ;;
    flutter|bun|npm|pnpm|yarn|cargo|go)
      if [ "${t[i+1]:-}" != "test" ]; then
        return 1
      fi
      case "${t[i]}" in
        flutter) policy="flutter" ;;
        cargo) policy="cargo" ;;
        go) policy="go" ;;
        *) policy="js" ;;
      esac
      i=$((i + 2)) ;;
    php)
      if [ "${t[i+1]:-}" = "artisan" ] && [ "${t[i+2]:-}" = "test" ]; then
        policy="phpunit"; i=$((i + 3))
      elif [ "${t[i+1]:-}" = "vendor/bin/phpunit" ] \
        || [ "${t[i+1]:-}" = "./vendor/bin/phpunit" ]; then
        policy="phpunit"; i=$((i + 2))
      else
        return 1
      fi ;;
    npx)
      if [ "${t[i+1]:-}" != "vitest" ] && [ "${t[i+1]:-}" != "jest" ]; then
        return 1
      fi
      policy="js"; i=$((i + 2)) ;;
    *)
      return 1 ;;
  esac
  # Options et arguments restants : chaque token doit être sûr et, s'il est
  # une option, explicitement autorisée pour le lanceur.
  k=$i
  while [ "$k" -lt "$n" ]; do
    tok=${t[k]}
    if tok_abs "$tok" || tok_dotdot "$tok"; then
      return 1
    fi
    case "$tok" in
      --*)
        name=${tok%%=*}
        if [[ "$tok" == *"="* ]]; then
          has_eq=1
          val=${tok#*=}
        else
          has_eq=0
          val=""
        fi
        if ! mode=$(opt_allowed "$policy" "$name"); then
          return 1
        fi
        if [ "$mode" = "none" ]; then
          if [ "$has_eq" -eq 1 ]; then
            return 1
          fi
        else
          if [ "$has_eq" -eq 0 ]; then
            if [ "$((k + 1))" -lt "$n" ]; then
              val=${t[k+1]}
              k=$((k + 1))
            else
              return 1
            fi
          fi
          if ! check_value "$val"; then
            return 1
          fi
          # Un manifeste cargo ne peut être qu'un fichier Cargo.toml du dépôt.
          if [ "$name" = "--manifest-path" ] && [ "${val##*/}" != "Cargo.toml" ]; then
            return 1
          fi
        fi
        ;;
      -*)
        if [[ "$tok" == *"="* ]]; then
          name=${tok%%=*}
          has_eq=1
          val=${tok#*=}
        else
          name=$tok
          has_eq=0
          val=""
        fi
        if ! mode=$(short_opt_allowed "$policy" "$name"); then
          return 1
        fi
        if [ "$mode" = "none" ]; then
          if [ "$has_eq" -eq 1 ]; then
            return 1
          fi
        else
          if [ "$has_eq" -eq 0 ]; then
            if [ "$((k + 1))" -lt "$n" ]; then
              val=${t[k+1]}
              k=$((k + 1))
            else
              return 1
            fi
          fi
          if ! check_value "$val"; then
            return 1
          fi
        fi
        ;;
      *)
        # Argument : déjà vérifié (pas de chemin absolu, pas de segment « .. »).
        ;;
    esac
    k=$((k + 1))
  done
  return 0
}
