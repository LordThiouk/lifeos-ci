#!/usr/bin/env bash
# Source unique du validateur de commandes de test.
#
# Un seul fichier partagé par opencode/verify-raw-tests.sh
# (validate-cmd / run) et opencode/isa-features.sh (test-cmds) :
# toute commande de test passée par l'un passe par l'autre.
#
# Règles (analyse token par token, après découpage) :
# - refuse les constructions shell non sûres ( ; & | $ ` < > ( ) ),
#   des guillemets non équilibrés et des caractères hors jeu ;
# - refuse les traversées « .. » et tout chemin absolu, y compris dans
#   la valeur d'une option (--opt=/..., -o/..., =/... ) ;
# - la commande doit commencer par un lanceur de test connu ;
# - seules les options explicitement autorisées par lanceur sont
#   acceptées (aucune option courte, aucune option inconnue, y compris
#   collée comme -pfoo / -cfoo) ; les valeurs d'option doivent être sûres.
# Les options autorisées : --directory (uv run) et --filter (php artisan test).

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

# validate_test_cmd <cmd> : retourne 0 si la commande est sûre, 1 sinon.
validate_test_cmd() {
  local cmd=${1-} dq sq bare tok val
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
  if [[ "$bare" == *..* ]]; then
    return 1
  fi
  read -r -a t <<< "$cmd" || true
  n=${#t[@]}
  if [ "$n" -lt 1 ]; then
    return 1
  fi
  i=0
  policy=""
  # Préfixe optionnel « uv run [--directory <d>] ».
  if [ "${t[0]}" = "uv" ] && [ "${t[1]:-}" = "run" ]; then
    i=2
    if [ "$i" -lt "$n" ] && [ "${t[i]}" = "--directory" ]; then
      if [ "$((i + 1))" -lt "$n" ]; then
        i=$((i + 2))
      else
        return 1
      fi
    elif [ "$i" -lt "$n" ] && [[ "${t[i]}" == --directory=* ]]; then
      i=$((i + 1))
    fi
  fi
  # Détection du lanceur (nombre de tokens du lanceur) et fin de la partie
  # lanceur ; policy détermine les options autorisées.
  case "${t[i]:-}" in
    pytest|phpunit|vitest|jest|vendor/bin/phpunit)
      i=$((i + 1)) ;;
    python|python3)
      if [ "${t[i+1]:-}" != "-m" ] || [ "${t[i+2]:-}" != "pytest" ]; then
        return 1
      fi
      i=$((i + 3)) ;;
    flutter|bun|npm|pnpm|yarn|cargo|go)
      if [ "${t[i+1]:-}" != "test" ]; then
        return 1
      fi
      i=$((i + 2)) ;;
    php)
      if [ "${t[i+1]:-}" != "artisan" ] || [ "${t[i+2]:-}" != "test" ]; then
        return 1
      fi
      policy="php"
      i=$((i + 3)) ;;
    npx)
      if [ "${t[i+1]:-}" != "vitest" ] && [ "${t[i+1]:-}" != "jest" ]; then
        return 1
      fi
      i=$((i + 2)) ;;
    *)
      return 1 ;;
  esac
  # Options et arguments restants : chaque token doit être sûr et, s'il est
  # une option, explicitement autorisée pour le lanceur.
  k=$i
  while [ "$k" -lt "$n" ]; do
    tok=${t[k]}
    if tok_abs "$tok"; then
      return 1
    fi
    case "$tok" in
      --*)
        name=${tok%%=*}
        name=${name#--}
        if [ "$policy" = "php" ]; then
          if [ "$name" != "filter" ]; then
            return 1
          fi
        else
          return 1
        fi
        if [[ "$tok" == *"="* ]]; then
          val=${tok#*=}
        else
          if [ "$((k + 1))" -lt "$n" ]; then
            val=${t[k+1]}
            k=$((k + 1))
          else
            return 1
          fi
        fi
        if tok_abs "$val"; then
          return 1
        fi
        ;;
      -*)
        # Aucune option courte n'est explicitement autorisée (y compris
        # les collées comme -pfoo, -cfoo).
        return 1
        ;;
      *)
        # Argument : sûre (pas de chemin absolu, pas de « .. », déjà vérifié).
        ;;
    esac
    k=$((k + 1))
  done
  return 0
}
