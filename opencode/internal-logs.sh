#!/usr/bin/env bash
# Journaux internes d'opencode : collecte bornée, masquage, archivage et push génériques.
# Utilisé par _agent-run.yml pour TOUTES les tentatives et TOUS les agents.
#
#   internal-logs.sh collect --dir DIR [--dir DIR2 ...] --since FILE --out DIR --label LABEL \
#       --redact SCRIPT [--key-file FILE] [--max-bytes N] [--excerpt-lines N] [--reason R] [--print]
#   internal-logs.sh show --file SUMMARY [--lines N]
#   internal-logs.sh push --archive DIR --repo NOM --job JOB --run RUN \
#       [--remote URL] [--token-stdin] [--gitleaks BIN] [--gitleaks-config CFG] [--branch BR]
#
# Règles :
#  - le brut n'est JAMAIS copié dans l'archive : chaque fichier passe par redact-log.sh ;
#  - le résumé est masqué une seconde fois avant écriture/affichage ;
#  - aucun secret, jeton ou clé n'est jamais imprimé ;
#  - le push est non forcé, vers fullrun-logs/* uniquement, et refusé si le contrôle
#    anti-secrets (gitleaks) échoue.
set +x
set -uo pipefail

il_error() { printf '::error::%s\n' "$1" >&2; }
il_warn() { printf '::warning::%s\n' "$1" >&2; }

safe_name() {
  printf '%s' "$1" | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//' | cut -c1-120
}

cmd_collect() {
  local -a dirs=()
  local since="" out="" label="" redact="" key="/dev/null"
  local max_bytes="${OC_LOG_MAX:-5242880}" excerpt_lines=80 reason="attempt" do_print=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --dir) dirs+=("${2-}"); shift 2 ;;
      --since) since="${2-}"; shift 2 ;;
      --out) out="${2-}"; shift 2 ;;
      --label) label="${2-}"; shift 2 ;;
      --redact) redact="${2-}"; shift 2 ;;
      --key-file) key="${2-}"; shift 2 ;;
      --max-bytes) max_bytes="${2-}"; shift 2 ;;
      --excerpt-lines) excerpt_lines="${2-}"; shift 2 ;;
      --reason) reason="${2-}"; shift 2 ;;
      --print) do_print=1; shift ;;
      *) il_error "collect : option inconnue : $1"; return 2 ;;
    esac
  done
  [ -n "$out" ] && [ -n "$label" ] && [ -n "$redact" ] \
    || { il_error "collect : --out, --label et --redact requis"; return 2; }
  [ -f "$redact" ] || { il_error "collect : redact-log.sh introuvable : $redact"; return 2; }
  [[ "$max_bytes" =~ ^[0-9]{4,9}$ ]] || max_bytes=5242880
  [[ "$excerpt_lines" =~ ^[0-9]{1,5}$ && "$excerpt_lines" -ge 1 ]] || excerpt_lines=80

  local safe_label dest n=0 archived=0
  safe_label=$(safe_name "$label")
  [ -n "$safe_label" ] || safe_label=attempt
  dest="$out/$safe_label"
  mkdir -p "$dest" || { il_error "collect : dossier de sortie inaccessible : $out"; return 3; }
  find "$dest" -maxdepth 1 -type f -name '*.log' -delete 2>/dev/null || true

  local -a files=()
  # Plusieurs dossiers possibles : journaux opencode ET export des sessions
  # (agent principal + sous-agents enfants, voir agent-trace.py).
  local dir
  for dir in "${dirs[@]+"${dirs[@]}"}"; do
    [ -n "$dir" ] && [ -d "$dir" ] || continue
    while IFS= read -r -d '' f; do
      [ -f "$f" ] && files+=("$f")
    done < <(if [ -n "$since" ] && [ -f "$since" ]; then
               find "$dir" -type f -newer "$since" -print0 2>/dev/null
             else
               find "$dir" -type f -print0 2>/dev/null
             fi | sort -z)
  done

  local f base target
  local -a archived_files=() archived_paths=()
  for f in "${files[@]}"; do
    [ -n "$f" ] || continue
    n=$((n + 1))
    base=$(safe_name "$(basename -- "$f")")
    [ -n "$base" ] || base="log$n"
    target="$dest/$(printf '%02d-%s' "$n" "$base")"
    if OC_ISA_KEY_FILE="$key" OC_LOG_MAX="$max_bytes" \
         bash "$redact" "$f" "$target" 2>/dev/null; then
      if [ -s "$target" ]; then
        archived=$((archived + 1))
        archived_files+=("$(basename -- "$target")")
        archived_paths+=("$target")
      else
        rm -f "$target"
      fi
    else
      rm -f "$target"
      il_warn "collect : masquage impossible pour un journal interne ($safe_label)"
    fi
  done

  local raw_summary="$dest/.summary.raw.$$" summary="$dest/summary.log"
  {
    printf '=== journaux internes opencode : %s (raison=%s) ===\n' "$safe_label" "$reason"
    if [ "$archived" -eq 0 ]; then
      printf 'aucun journal interne produit pour cette tentative\n'
    else
      printf 'fichiers archivés (%d) :\n' "$archived"
      printf '%s\n' "${archived_files[@]}" | sed 's/^/  - /'
      local tf
      for tf in "${archived_paths[@]}"; do
        case "$tf" in
          *agents.table.log)
            printf '\n--- sous-agents (sessions principale et enfants) ---\n'
            head -n 60 "$tf" | sed 's/^/  /'
            ;;
        esac
      done
      printf '\n--- extrait synthétique (erreurs/avertissements/timeout/statuts) ---\n'
      local found=0 line
      while IFS= read -r line; do
        [ -n "$line" ] || continue
        printf '  %s\n' "$line"
        found=$((found + 1))
      done < <(cat "${archived_paths[@]}" 2>/dev/null | tr -d '\r' \
                 | grep -iE '(^|[^A-Za-z0-9_])(error|fatal|warn(ing)?|timeout|timed out|status|fail(ed|ure)?|quota|429|rate.?limit|exception|panic|abort)([^A-Za-z0-9_]|$)' \
                 | tail -n "$excerpt_lines")
      [ "$found" -gt 0 ] || printf '  (aucune ligne correspondante)\n'
      printf '\n--- dernières lignes ---\n'
      cat "${archived_paths[@]}" 2>/dev/null | tr -d '\r' | tail -n 20 | sed 's/^/  /'
    fi
  } > "$raw_summary" 2>/dev/null

  if ! OC_ISA_KEY_FILE="$key" OC_LOG_MAX="$max_bytes" \
       bash "$redact" "$raw_summary" "$summary" 2>/dev/null; then
    rm -f "$raw_summary" "$summary"
    il_warn "collect : résumé des journaux internes non généré (masquage en échec)"
    return 4
  fi
  rm -f "$raw_summary"
  printf 'internal-logs: %s — %d fichier(s) archivé(s)\n' "$safe_label" "$archived"
  if [ "$do_print" -eq 1 ] && [ -s "$summary" ]; then
    head -n "$((excerpt_lines + 60))" "$summary"
  fi
  return 0
}

cmd_show() {
  local file="" lines=160
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --file) file="${2-}"; shift 2 ;;
      --lines) lines="${2-}"; shift 2 ;;
      *) il_error "show : option inconnue : $1"; return 2 ;;
    esac
  done
  [ -n "$file" ] || { il_error "show : --file requis"; return 2; }
  [[ "$lines" =~ ^[0-9]{1,5}$ && "$lines" -ge 1 ]] || lines=160
  [ -f "$file" ] || return 0
  head -n "$lines" "$file"
}

cmd_push() {
  local archive="" repo="" job="" run_id="" remote="" branch=""
  local token_stdin=0 gitleaks="" glcfg=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --archive) archive="${2-}"; shift 2 ;;
      --repo) repo="${2-}"; shift 2 ;;
      --job) job="${2-}"; shift 2 ;;
      --run) run_id="${2-}"; shift 2 ;;
      --remote) remote="${2-}"; shift 2 ;;
      --branch) branch="${2-}"; shift 2 ;;
      --token-stdin) token_stdin=1; shift ;;
      --gitleaks) gitleaks="${2-}"; shift 2 ;;
      --gitleaks-config) glcfg="${2-}"; shift 2 ;;
      *) il_error "push : option inconnue : $1"; return 2 ;;
    esac
  done
  if [ "$token_stdin" -eq 1 ]; then
    IFS= read -r TOKEN || true
    exec 0</dev/null
  else
    TOKEN=""
  fi
  [ -n "$archive" ] && [ -d "$archive" ] || { echo "internal-logs: archive absente, rien à pousser"; return 0; }
  [ -n "$repo" ] || { il_error "push : --repo requis"; return 2; }
  [[ "$repo" =~ ^[A-Za-z0-9._-]+$ && "$repo" != *..* ]] || { il_error "push : dépôt invalide"; return 2; }
  [[ "$job" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$ ]] || { il_error "push : job invalide"; return 2; }
  [[ "$run_id" =~ ^[0-9]{1,20}$ ]] || { il_error "push : run invalide"; return 2; }
  [ -n "$branch" ] || branch="fullrun-logs/${job}-${run_id}-internal"
  [[ "$branch" =~ ^fullrun-logs/[A-Za-z0-9._-]{1,120}$ ]] || { il_error "push : branche interdite"; return 2; }
  if [ -z "$remote" ]; then
    remote="https://github.com/LordThiouk/${repo}.git"
  fi

  # `w` reste global : le trap EXIT s'exécute après le retour de la fonction, quand une
  # variable `local` n'existe plus (« w: unbound variable » sous set -u, dossier non effacé).
  w=$(mktemp -d "${TMPDIR:-/tmp}/internal-logs.XXXXXX") || { il_warn "push : dossier temporaire impossible"; return 3; }
  trap 'rm -rf "${w:-}"' EXIT
  local scan="$w/archive"
  mkdir -p "$scan"
  cp -a "$archive"/. "$scan"/ 2>/dev/null || true
  find "$scan" -type l -delete 2>/dev/null || true
  find "$scan" -type f -empty -delete 2>/dev/null || true
  if [ -z "$(find "$scan" -type f -print -quit 2>/dev/null)" ]; then
    echo "internal-logs: aucun fichier à pousser"
    return 0
  fi

  if [ -n "$gitleaks" ] && [ -x "$gitleaks" ]; then
    local -a glargs=()
    [ -n "$glcfg" ] && [ -s "$glcfg" ] && glargs=(--config "$glcfg")
    local grc=0
    timeout -k 5 120 "$gitleaks" dir "${glargs[@]}" --no-banner --redact \
      --exit-code 1 --report-path "$w/gitleaks.json" "$scan" >/dev/null 2>&1 || grc=$?
    if [ "$grc" -ne 0 ]; then
      il_error "internal-logs : contrôle anti-secrets en échec (code $grc), archivage refusé"
      return 5
    fi
  fi

  local dest="$w/repo"
  mkdir -p "$dest"
  local rel=".fullrun/logs/${job}-${run_id}/internal"
  mkdir -p "$dest/$rel"
  cp -a "$scan"/. "$dest/$rel"/ 2>/dev/null || true

  g() {
    env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$w" \
      GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
      GIT_AUTHOR_NAME=Nix GIT_AUTHOR_EMAIL=ci@lifeos.local \
      GIT_COMMITTER_NAME=Nix GIT_COMMITTER_EMAIL=ci@lifeos.local \
      GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/dev/null \
      git -C "$dest" "$@"
  }
  g init -q || { il_warn "push : initialisation git impossible"; return 3; }
  g add -A -- "$rel" || { il_warn "push : ajout des fichiers impossible"; return 3; }
  g commit --no-verify -q -m "chore(ci): journaux internes opencode ${job} (${run_id}) — branche à supprimer après lecture" \
    || { il_warn "push : commit impossible"; return 3; }

  local auth=""
  [ -n "${TOKEN:-}" ] && auth=$(printf 'x-access-token:%s' "$TOKEN" | base64 -w0)
  local try
  for try in 1 2 3; do
    local rc=0
    [ "$try" -eq 1 ] || sleep "${IL_RETRY_SEC:-5}"
    if [ -n "$auth" ]; then
      timeout -k 5 60 env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$w" \
        GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false \
        GIT_CONFIG_COUNT=2 \
        GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/dev/null \
        GIT_CONFIG_KEY_1=http.https://github.com/.extraheader GIT_CONFIG_VALUE_1="AUTHORIZATION: basic $auth" \
        git -C "$dest" push --no-verify --porcelain "$remote" "HEAD:refs/heads/$branch" >/dev/null 2>&1 || rc=$?
    else
      timeout -k 5 60 env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$w" \
        GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false \
        GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/dev/null \
        git -C "$dest" push --no-verify --porcelain "$remote" "HEAD:refs/heads/$branch" >/dev/null 2>&1 || rc=$?
    fi
    if [ "$rc" -eq 0 ]; then
      echo "internal-logs: archivés sur $branch ($(find "$scan" -type f 2>/dev/null | wc -l | tr -d ' ') fichier(s))"
      return 0
    fi
  done
  il_warn "push : envoi des journaux internes impossible sur $branch"
  return 6
}

usage() {
  cat >&2 <<'USAGE'
usage: internal-logs.sh collect --dir D --since F --out O --label L --redact R [options]
       internal-logs.sh show --file F [--lines N]
       internal-logs.sh push --archive D --repo R --job J --run N [options]
USAGE
}

case "${1:-}" in
  collect) shift; cmd_collect "$@" ;;
  show) shift; cmd_show "$@" ;;
  push) shift; cmd_push "$@" ;;
  *) usage; exit 2 ;;
esac
