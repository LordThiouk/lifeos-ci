#!/usr/bin/env bash
# Cache et assemblage des verdicts verify, sans modèle.
#
#   opencode/verify-verdict.sh key <isa> <feature> <role> <files_hash>
#   opencode/verify-verdict.sh get --cache-dir D --isa I --feature F --role R --files-hash H
#   opencode/verify-verdict.sh put --cache-dir D --isa I --feature F --role R \
#                                  --files-hash H --verdict PASS|BLOCK [--reason T] [--sha S] [--model M]
#   opencode/verify-verdict.sh put-failure --cache-dir D --isa I --feature F --role R \
#                                  --files-hash H [--status S] [--reason T] [--sha S] [--model M]
#   opencode/verify-verdict.sh get-failure --cache-dir D --isa I --feature F --role R --files-hash H
#   opencode/verify-verdict.sh from-task-done <fichier>
#   opencode/verify-verdict.sh assemble --cache-dir D --isa I [--role R] [--json]
#
# Clé : (ISA, feature, rôle, hash des fichiers de la feature). Un PASS n'est
# réutilisé que si le hash est identique ; si seuls l'ISA ou le carry changent,
# les fichiers n'ont pas bougé et le PASS reste valide. Un BLOCK n'est jamais
# réutilisé comme PASS.
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

json_escape() {
  local s=${1-}
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  s=${s//$'\n'/\\n}
  s=${s//$'\r'/\\r}
  s=${s//$'\t'/\\t}
  printf '%s' "$s"
}

slug() {
  local s=${1-}
  printf '%s' "$s" | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//'
}

isa_slug() {
  local p=${1-}
  p=${p##*/}
  p=${p%.md}
  [ -n "$p" ] || p=isa
  slug "$p"
}

key() {
  printf '%s\n%s\n%s\n%s\n' "$1" "$2" "$3" "$4" | sha256sum | awk '{print $1}'
}

verdict_path() {
  local cache=$1 isa=$2 feature=$3 role=$4
  printf '%s/verdicts/%s/%s/%s.json\n' "$cache" "$(isa_slug "$isa")" "$(slug "$feature")" "$(slug "$role")"
}

failure_path() {
  local cache=$1 isa=$2 feature=$3 role=$4
  printf '%s/verdicts/%s/%s/%s.failure.json\n' "$cache" "$(isa_slug "$isa")" "$(slug "$feature")" "$(slug "$role")"
}

cmd_get() {
  local cache="" isa="" feature="" role="" hash=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --role) role=$2; shift 2 ;;
      --files-hash) hash=$2; shift 2 ;;
      *) die "option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$feature" ] && [ -n "$role" ] && [ -n "$hash" ] \
    || die "get : arguments manquants"
  local f
  f=$(verdict_path "$cache" "$isa" "$feature" "$role")
  [ -f "$f" ] || return 1
  command -v jq >/dev/null 2>&1 || die "jq requis pour lire le cache"
  jq -e --arg h "$hash" '.files_hash == $h and .verdict == "PASS"' "$f" >/dev/null 2>&1 || return 1
  jq -r '.verdict' "$f"
}

cmd_put() {
  local cache="" isa="" feature="" role="" hash="" verdict="" reason="" sha="" model=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --role) role=$2; shift 2 ;;
      --files-hash) hash=$2; shift 2 ;;
      --verdict) verdict=$2; shift 2 ;;
      --reason) reason=$2; shift 2 ;;
      --sha) sha=$2; shift 2 ;;
      --model) model=$2; shift 2 ;;
      *) die "option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$feature" ] && [ -n "$role" ] \
    && [ -n "$hash" ] && [ -n "$verdict" ] || die "put : arguments manquants"
  case "${verdict^^}" in
    PASS) verdict=PASS ;;
    BLOCK|FAIL) verdict=BLOCK ;;
    *) die "verdict invalide : $verdict (PASS ou BLOCK)" ;;
  esac
  command -v jq >/dev/null 2>&1 || die "jq requis pour écrire le cache"
  local f
  f=$(verdict_path "$cache" "$isa" "$feature" "$role")
  mkdir -p "$(dirname "$f")"
  jq -n \
    --arg isa "$isa" \
    --arg feature "$feature" \
    --arg role "$role" \
    --arg files_hash "$hash" \
    --arg verdict "$verdict" \
    --arg reason "$reason" \
    --arg sha "$sha" \
    --arg model "$model" \
    --arg updated_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    '{isa:$isa,feature:$feature,role:$role,files_hash:$files_hash,verdict:$verdict,
      reason:$reason,sha:$sha,model:$model,updated_at:$updated_at}' > "$f"
  # Un vrai verdict remplace une éventuelle note d'échec adjacente.
  rm -f "$(failure_path "$cache" "$isa" "$feature" "$role")"
  printf '%s\n' "$f"
}

cmd_put_failure() {
  local cache="" isa="" feature="" role="" hash="" status="sans-verdict" reason="" sha="" model=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --role) role=$2; shift 2 ;;
      --files-hash) hash=$2; shift 2 ;;
      --status) status=$2; shift 2 ;;
      --reason) reason=$2; shift 2 ;;
      --sha) sha=$2; shift 2 ;;
      --model) model=$2; shift 2 ;;
      *) die "option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$feature" ] && [ -n "$role" ] \
    && [ -n "$hash" ] || die "put-failure : arguments manquants"
  command -v jq >/dev/null 2>&1 || die "jq requis pour écrire le cache"
  local f
  f=$(failure_path "$cache" "$isa" "$feature" "$role")
  mkdir -p "$(dirname "$f")"
  # N'écrase jamais un verdict existant : la note vit à côté (<role>.failure.json).
  jq -n \
    --arg isa "$isa" \
    --arg feature "$feature" \
    --arg role "$role" \
    --arg files_hash "$hash" \
    --arg status "$status" \
    --arg reason "$reason" \
    --arg sha "$sha" \
    --arg model "$model" \
    --arg updated_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    '{kind:"failure",isa:$isa,feature:$feature,role:$role,files_hash:$files_hash,
      status:$status,reason:$reason,sha:$sha,model:$model,updated_at:$updated_at}' > "$f"
  printf '%s\n' "$f"
}

cmd_get_failure() {
  local cache="" isa="" feature="" role="" hash="" field=reason
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --role) role=$2; shift 2 ;;
      --files-hash) hash=$2; shift 2 ;;
      --field) field=$2; shift 2 ;;
      *) die "option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] && [ -n "$feature" ] && [ -n "$role" ] && [ -n "$hash" ] \
    || die "get-failure : arguments manquants"
  local f
  f=$(failure_path "$cache" "$isa" "$feature" "$role")
  [ -f "$f" ] || return 1
  command -v jq >/dev/null 2>&1 || die "jq requis pour lire le cache"
  jq -e --arg h "$hash" '.files_hash == $h' "$f" >/dev/null 2>&1 || return 1
  case "$field" in
    status|reason|sha|model|files_hash) jq -r --arg k "$field" '.[$k] // ""' "$f" ;;
    *) die "get-failure : champ inconnu : $field" ;;
  esac
}

cmd_from_task_done() {
  local file=${1-}
  [ -n "$file" ] && [ -f "$file" ] || die "from-task-done : fichier introuvable"
  local first
  first=$(head -n1 "$file" | tr -d '\r')
  case "$first" in
    '{"status":"pass"}') printf 'PASS\n' ;;
    '{"status":"block"}'|'{"status":"fail"}') printf 'BLOCK\n' ;;
    *) printf 'BLOCK\n' ;;
  esac
}

cmd_assemble() {
  local cache="" isa="" role="" json=0 repo=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --cache-dir) cache=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --role) role=$2; shift 2 ;;
      --repo) repo=$2; shift 2 ;;
      --json) json=1; shift ;;
      *) die "option inconnue : $1" ;;
    esac
  done
  [ -n "$cache" ] && [ -n "$isa" ] || die "assemble : --cache-dir et --isa requis"
  [ -f "$isa" ] || die "assemble : ISA introuvable"
  [ -n "$repo" ] || repo=${VERIFY_REPO:-$PWD}
  [ -d "$repo" ] || die "assemble : --repo introuvable"

  local script_dir
  script_dir=$(cd "$(dirname "$0")" && pwd)
  local list_json
  list_json=$("$script_dir/isa-features.sh" list "$isa" --json)
  command -v jq >/dev/null 2>&1 || die "jq requis pour assembler"

  local ids=() id verdict reason details=""
  mapfile -t ids < <(printf '%s' "$list_json" | jq -r '.features[].id')
  [ "${#ids[@]}" -gt 0 ] || die "assemble : aucune feature dans l'ISA"

  local all_pass=1
  for id in "${ids[@]}"; do
    local hash f ff v r
    hash=$("$script_dir/isa-features.sh" hash "$isa" --feature "$id" --repo "$repo")
    f=$(verdict_path "$cache" "$isa" "$id" "${role:-all}")
    ff=$(failure_path "$cache" "$isa" "$id" "${role:-all}")
    v=""
    r=""
    if [ -f "$ff" ] && jq -e --arg h "$hash" '.files_hash == $h' "$ff" >/dev/null 2>&1; then
      v=WAITING
      r=$(jq -r '.reason // "échec sans verdict"' "$ff")
    elif [ -f "$f" ] && jq -e --arg h "$hash" '.files_hash == $h' "$f" >/dev/null 2>&1; then
      v=$(jq -r '.verdict' "$f")
      r=$(jq -r '.reason // ""' "$f")
    else
      v=BLOCK
      r="verdict absent pour le hash courant"
    fi
    if [ "$v" != PASS ]; then
      all_pass=0
      details+="${id}:${r:-BLOCK};"
    fi
  done

  if [ "$all_pass" -eq 1 ]; then
    if [ "$json" -eq 1 ]; then
      printf '{"isa":"%s","verdict":"PASS","features":[' "$(json_escape "$isa")"
      local first=1
      for id in "${ids[@]}"; do
        [ "$first" -eq 1 ] || printf ','
        first=0
        printf '{"id":"%s","verdict":"PASS"}' "$(json_escape "$id")"
      done
      printf ']}\n'
    else
      printf 'PASS %s : %s features\n' "$isa" "${#ids[@]}"
    fi
    return 0
  fi

  if [ "$json" -eq 1 ]; then
    printf '{"isa":"%s","verdict":"BLOCK","blocked":"%s","features":[' \
      "$(json_escape "$isa")" "$(json_escape "$details")"
    local first=1
    for id in "${ids[@]}"; do
      [ "$first" -eq 1 ] || printf ','
      first=0
      local f ff v r hh
      f=$(verdict_path "$cache" "$isa" "$id" "${role:-all}")
      ff=$(failure_path "$cache" "$isa" "$id" "${role:-all}")
      hh=$("$script_dir/isa-features.sh" hash "$isa" --feature "$id" --repo "$repo")
      v=""; r=""
      if [ -f "$ff" ] && jq -e --arg h "$hh" '.files_hash == $h' "$ff" >/dev/null 2>&1; then
        v=WAITING
        r=$(jq -r '.reason // "échec sans verdict"' "$ff" 2>/dev/null || true)
      elif [ -f "$f" ]; then
        v=$(jq -r '.verdict // "BLOCK"' "$f" 2>/dev/null || echo BLOCK)
        r=$(jq -r '.reason // ""' "$f" 2>/dev/null || true)
      fi
      [ -n "$v" ] || v=BLOCK
      printf '{"id":"%s","verdict":"%s","reason":"%s"}' \
        "$(json_escape "$id")" "$(json_escape "$v")" "$(json_escape "$r")"
    done
    printf ']}\n'
  else
    printf 'BLOCK %s : %s\n' "$isa" "$details"
  fi
  return 1
}

main() {
  local cmd=${1-}
  [ -n "$cmd" ] || usage
  shift || true
  case "$cmd" in
    key) [ "$#" -eq 4 ] || die "key : 4 arguments"; key "$@" ;;
    get) cmd_get "$@" ;;
    put) cmd_put "$@" ;;
    put-failure) cmd_put_failure "$@" ;;
    get-failure) cmd_get_failure "$@" ;;
    from-task-done) cmd_from_task_done "$@" ;;
    assemble) cmd_assemble "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
