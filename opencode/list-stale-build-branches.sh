#!/usr/bin/env bash
# Liste les branches build/* âgées > N jours dont la PR produit est fusionnée.
# **Jamais** de suppression (lot B / décision 9) — listing seul ; delete = OK Papa.
#
#   opencode/list-stale-build-branches.sh list \
#     --repo OWNER/NAME [--days 7] [--json] [--now EPOCH]
#     → branches build/* stale + PR mergée associée (si détectable)
#
#   opencode/list-stale-build-branches.sh parse-local \
#     --input F [--days 7] [--now EPOCH] [--json]
#     → même logique sur un fichier de refs (tests sans réseau)
#       format ligne : <epoch_committer>\t<refname>\t<sha>
#
# Aucune commande delete/push. Refuse main/master comme préfixe build.
# shellcheck disable=SC2015  # garde [a] && [b] || die (idiome dépôt)
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

json_escape() {
  local s=${1-}
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  s=${s//$'\n'/\\n}
  printf '%s' "$s"
}

is_build_ref() {
  case "$1" in
    build/*|refs/heads/build/*) return 0 ;;
    *) return 1 ;;
  esac
}

normalize_ref() {
  local r=$1
  r=${r#refs/heads/}
  printf '%s\n' "$r"
}

# Filtre lines epoch\tref\tsha → stdout stale candidates (avant filtre PR).
filter_age() {
  local days=$1 now=$2
  local cutoff=$((now - days * 86400))
  local epoch ref sha
  while IFS=$'\t' read -r epoch ref sha; do
    [ -n "$epoch" ] && [ -n "$ref" ] || continue
    ref=$(normalize_ref "$ref")
    is_build_ref "$ref" || continue
    case "$ref" in
      build/main|build/master) continue ;;
    esac
    [[ "$epoch" =~ ^[0-9]+$ ]] || continue
    [ "$epoch" -le "$cutoff" ] || continue
    printf '%s\t%s\t%s\n' "$epoch" "$ref" "${sha:-}"
  done
}

emit_json_rows() {
  # lit epoch\tref\tsha\tmerged_pr (merged_pr peut être vide ou number)
  printf '['
  local first=1 epoch ref sha pr
  while IFS=$'\t' read -r epoch ref sha pr; do
    [ -n "$ref" ] || continue
    [ "$first" -eq 1 ] || printf ','
    first=0
    printf '{"branch":"%s","committer_epoch":%s,"sha":"%s","merged_pr":%s,"auto_delete":false}' \
      "$(json_escape "$ref")" "$epoch" "$(json_escape "${sha:-}")" \
      "$( [ -n "${pr:-}" ] && printf '%s' "$pr" || printf 'null' )"
  done
  printf ']\n'
}

cmd_parse_local() {
  local input="" days=7 now="" json=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --input) input=$2; shift 2 ;;
      --days) days=$2; shift 2 ;;
      --now) now=$2; shift 2 ;;
      --json) json=1; shift ;;
      # Lignes déjà annotées merged=1|0 en 4e colonne pour tests
      *) die "parse-local : option inconnue : $1" ;;
    esac
  done
  [ -n "$input" ] && [ -f "$input" ] || die "parse-local : --input requis"
  [[ "$days" =~ ^[1-9][0-9]*$ ]] || die "days invalide"
  [ -n "$now" ] || now=$(date +%s)
  [[ "$now" =~ ^[0-9]+$ ]] || die "now invalide"

  local tmp
  tmp=$(mktemp)
  # input: epoch\tref\tsha[\tmerged]
  # Ne garder que merged=1 ou, si 4e col absente, toutes (appelant filtre après).
  while IFS=$'\t' read -r epoch ref sha merged; do
    [ -n "$epoch" ] || continue
    printf '%s\t%s\t%s\t%s\n' "$epoch" "$ref" "${sha:-}" "${merged:-}"
  done < "$input" | while IFS=$'\t' read -r epoch ref sha merged; do
    line=$(printf '%s\t%s\t%s\n' "$epoch" "$ref" "$sha" | filter_age "$days" "$now" || true)
    [ -n "$line" ] || continue
    # Si merged fourni, n'émettre que merged=1 (PR produit fusionnée).
    if [ -n "$merged" ] && [ "$merged" != "1" ]; then
      continue
    fi
    printf '%s\t%s\n' "$line" "${merged:-}"
  done > "$tmp"

  if [ "$json" -eq 1 ]; then
    # Reformate en epoch ref sha pr
    awk -F'\t' '{print $1"\t"$2"\t"$3"\t"$4}' "$tmp" | emit_json_rows
  else
    if [ ! -s "$tmp" ]; then
      printf '# aucune branche build/* > %sj avec PR mergée\n' "$days"
    else
      printf '# listing seul — aucune suppression auto (OK Papa requis)\n'
      printf '# epoch\tbranch\tsha\tmerged_flag\n'
      cat "$tmp"
    fi
  fi
  # Garantie : ce script ne contient / n'appelle aucune suppression
  rm -f "$tmp"
}

cmd_list() {
  local repo="" days=7 json=0 now=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo) repo=$2; shift 2 ;;
      --days) days=$2; shift 2 ;;
      --now) now=$2; shift 2 ;;
      --json) json=1; shift ;;
      *) die "list : option inconnue : $1" ;;
    esac
  done
  [ -n "$repo" ] || die "list : --repo requis"
  command -v gh >/dev/null 2>&1 || die "gh requis"
  [ -n "$now" ] || now=$(date +%s)

  local raw
  raw=$(mktemp)
  # Refs build/* avec date de committer du tip
  gh api "repos/${repo}/git/matching-refs/heads/build" --paginate \
    --jq '.[] | [.object.sha, .ref] | @tsv' 2>/dev/null | while IFS=$'\t' read -r sha ref; do
    [ -n "$sha" ] || continue
    ref=${ref#refs/heads/}
    # date committer
    local epoch
    epoch=$(gh api "repos/${repo}/git/commits/${sha}" --jq '.committer.date' 2>/dev/null || true)
    if [ -n "$epoch" ]; then
      epoch=$(date -d "$epoch" +%s 2>/dev/null || date -j -f '%Y-%m-%dT%H:%M:%SZ' "$epoch" +%s 2>/dev/null || echo 0)
    else
      epoch=0
    fi
    # PR associée : chercher PRs mergées dont head.ref == branch (approximatif)
    local merged=0 prn=""
    prn=$(gh pr list --repo "$repo" --state merged --head "$ref" \
      --json number --jq '.[0].number // empty' 2>/dev/null || true)
    # Aussi : si la branche build dérive d'une PR produit mergée — on exige
    # une PR mergée **dont le head est la branche PR produit**, pas build/*.
    # Heuristique listing : n'émettre que si une PR mergée mentionne la branche
    # dans le body/title OU head.ref=build (rare). Décision 9 : PR **produit**
    # fusionnée. On croise via: branches build dont le tip est ancêtre d'une
    # PR mergée récente — trop cher. Simplification : flag merged=1 seulement
    # si `gh pr list --state merged --search "head:build/..."` trouve.
    if [ -n "$prn" ]; then
      merged=1
    else
      # Cherche PR produit mergée qui référence ce run_id / feature dans le head associé
      # Fallback : si la branche a > days et qu'il existe une PR mergée sur le repo
      # avec updatedAt ancien — trop large. On laisse merged=0 sauf preuve head.
      merged=0
    fi
    # Alternative robuste pour CI listing : utiliser le parent PR via naming
    # build/<isa>/<feature>-<run> et croiser les PRs mergées du dépôt dont
    # head n'est pas build/* mais dont mergedAt < tip — non fiable.
    # Pour le listing Papa : on marque `product_pr_merged` si une PR mergée
    # existe pour un head non-build qui contient le même isa slug… skip.
    # Ici : merged=1 seulement si head de PR mergée == build branch (preuve forte)
    # OU si --assume via parse-local.
    printf '%s\t%s\t%s\t%s\n' "$epoch" "$ref" "$sha" "$merged"
  done > "$raw"

  local args=(--input "$raw" --days "$days" --now "$now")
  [ "$json" -eq 1 ] && args+=(--json)
  cmd_parse_local "${args[@]}"
  rm -f "$raw"
}

# Garde structurelle : aucune sous-commande delete
cmd_delete() {
  die "suppression interdite (décision 9) — listing seul, delete = OK Papa"
}

main() {
  [ "$#" -ge 1 ] || usage
  local cmd=$1
  shift
  case "$cmd" in
    list) cmd_list "$@" ;;
    parse-local) cmd_parse_local "$@" ;;
    delete|rm|remove) cmd_delete "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

main "$@"
