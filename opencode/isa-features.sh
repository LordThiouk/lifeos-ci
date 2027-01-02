#!/usr/bin/env bash
# Découpe un ISA en features vérifiables, sans modèle.
#
#   opencode/isa-features.sh list <isa> [--json]
#   opencode/isa-features.sh extract <isa> --feature <id> [--format text|json]
#   opencode/isa-features.sh files <isa> --feature <id>
#   opencode/isa-features.sh evidence <isa> --feature <id>
#   opencode/isa-features.sh test-cmds <isa> --feature <id> [--repo <dir>]
#   opencode/isa-features.sh human-only <isa> --feature <id>
#   opencode/isa-features.sh hash <isa> --feature <id> --repo <dir>
#   opencode/isa-features.sh changed <isa> --feature <id> --repo <dir> [--base main]
#   opencode/isa-features.sh filter <isa> --repo <dir> [--base main]
#                                  [--cache-dir <dir>] [--role <role>] [--json]
#
# Le format lu est celui de LifeOS : section `## Features`, blocs
# `### F<n> · <nom>` (F2.1 accepté) et lignes de claim `- [ ] ISC-…` /
# `- [x] ISC-…` (les lignes `- ISC-…` sans case sont aussi lues).
# Les features de moins de 3 ISC sont fusionnées avec leur voisine, de façon
# déterministe : la voisine précédente, sinon la suivante.
#
# Aucune écriture dans le dépôt cible : `hash`, `changed` et `filter` sont en
# lecture seule (`git diff`, `git cat-file`, `git hash-object`).
set -euo pipefail

TMP_DIRS=()
TMP_FILES=()
new_tmpdir() { local d; d=$(mktemp -d); TMP_DIRS+=("$d"); printf '%s\n' "$d"; }
new_tmpfile() { local f; f=$(mktemp); TMP_FILES+=("$f"); printf '%s\n' "$f"; }
cleanup_tmp() {
  local x
  for x in "${TMP_DIRS[@]:-}"; do [ -n "$x" ] && rm -rf "$x"; done
  for x in "${TMP_FILES[@]:-}"; do [ -n "$x" ] && rm -f "$x"; done
  return 0
}
trap cleanup_tmp EXIT

PROG=${0##*/}
# Source unique du validateur de commandes de test (partagé avec
# opencode/verify-raw-tests.sh).
# shellcheck source=test-cmd-validate.sh
# shellcheck disable=SC1091
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test-cmd-validate.sh"
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//' >&2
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

json_array() {
  local first=1 x
  printf '['
  while IFS= read -r x; do
    [ -n "$x" ] || continue
    [ "$first" -eq 1 ] || printf ','
    first=0
    printf '"%s"' "$(json_escape "$x")"
  done
  printf ']'
}

uniq_lines() { awk 'NF && !seen[$0]++'; }

# Normalise F2, f2, 2, F2.1 ; refuse tout le reste.
normalize_feature() {
  local f=${1-}
  f=${f^^}
  f=${f//[[:space:]]/}
  case "$f" in
    F[0-9]*) printf '%s\n' "$f" ;;
    [0-9]*) printf 'F%s\n' "$f" ;;
    *) return 1 ;;
  esac
}

feature_set() {
  # "F2+F2.1" -> lignes F2, F2.1 ; "F2" -> F2
  local raw=${1-} part
  local -a parts
  IFS='+' read -r -a parts <<< "$raw"
  for part in "${parts[@]}"; do
    [ -n "$part" ] || continue
    normalize_feature "$part" || die "feature invalide : $part"
  done | uniq_lines
}

# Extrait les features sources dans un dossier temporaire. Écrit index.tsv
# (id<TAB>nom) et <id>.body. Retourne 0 même si aucune feature : l'appelant
# décide alors du repli `## Claims`.
parse_features() {
  local isa=$1 dir=$2
  mkdir -p "$dir"
  awk -v dir="$dir" '
    function close_cur() { }
    BEGIN { inf = 0; cur = "" }
    /^##[ \t]+Features[ \t]*$/ { inf = 1; next }
    inf && /^##[ \t]+/ { inf = 0; cur = ""; next }
    inf && /^###[ \t]+F[0-9]+(\.[0-9]+)?[ \t]*[·\-–—]/ {
      line = $0
      if (!match(line, /F[0-9]+(\.[0-9]+)?/)) next
      id = substr(line, RSTART, RLENGTH)
      rest = line
      sub(/^###[ \t]+/, "", rest)
      sub(/^F[0-9]+(\.[0-9]+)?[ \t]*[·\-–—][ \t]*/, "", rest)
      cur = id
      print id "\t" rest >> (dir "/index.tsv")
      next
    }
    inf && cur != "" { print >> (dir "/" cur ".body") }
  ' "$isa"
}

parse_claims_fallback() {
  local isa=$1 dir=$2
  awk -v dir="$dir" '
    BEGIN { inc = 0 }
    /^##[ \t]+(Claims|Criteria|ISC Criteria)[ \t]*$/ { inc = 1; next }
    inc && /^##[ \t]+/ { inc = 0 }
    inc { print }
  ' "$isa" > "$dir/ALL.body"
  if [ -s "$dir/ALL.body" ]; then
    printf 'ALL\tWhole ISA\n' > "$dir/index.tsv"
  fi
}

extract_iscs() {
  local body=$1
  awk '
    {
      line = $0
      if (line !~ /^[[:space:]]*-/) next
      sub(/^[[:space:]]*-[[:space:]]*/, "", line)
      sub(/^-[[:space:]]*/, "", line)
      sub(/^\[[ xX]\][[:space:]]*/, "", line)
      gsub(/\*\*/, "", line)
      if (line ~ /^(ISC|Bridge)-[A-Za-z0-9_.-]+:[[:space:]]*RETIR[ÉE]/) next
      if (match(line, /^(ISC|Bridge)-[A-Za-z0-9_.-]+/)) {
        print substr(line, RSTART, RLENGTH)
      }
    }
  ' "$body" | uniq_lines
}

# Chemins candidats : backticks et chemins nus avec une extension connue.
extract_paths() {
  local file=$1
  grep -oE '([A-Za-z0-9_.@-]+/)+[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|toml|jsonl|json|xml|plist|gradle|properties|sh|rs|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)|[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|toml|jsonl|json|xml|plist|gradle|properties|sh|rs|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)' "$file" 2>/dev/null \
    | tr -d '`' \
    | sed -E 's/^[<]+//; s/[),;:<>]+$//' \
    | grep -vE '^[A-Za-z][A-Za-z0-9+.-]*://' \
    | grep -vE '^(github|gitlab|bitbucket)\.' \
    | uniq_lines || true
}

feature_files() {
  local isa=$1 wanted=$2
  local -a sources=()
  local s
  while IFS= read -r s; do [ -n "$s" ] && sources+=("$s"); done < <(feature_set "$wanted")
  [ "${#sources[@]}" -gt 0 ] || return 1

  local tmp
  tmp=$(new_tmpdir)
  parse_features "$isa" "$tmp/feat"
  [ -s "$tmp/feat/index.tsv" ] || parse_claims_fallback "$isa" "$tmp/feat"

  local id name body isc
  local -a ids=() names=()
  while IFS=$'\t' read -r id name; do
    ids+=("$id"); names+=("$name")
  done < "$tmp/feat/index.tsv"

  local i found=0 raw
  raw=$(new_tmpfile)
  for i in "${!ids[@]}"; do
    id=${ids[$i]}
    for s in "${sources[@]}"; do
      [ "$id" = "$s" ] || continue
      found=1
      body="$tmp/feat/$id.body"
      [ -f "$body" ] || continue
      extract_paths "$body" >> "$raw"
      while IFS= read -r isc; do
        [ -n "$isc" ] || continue
        grep -E "^[[:space:]]*\|[[:space:]]*${isc//./\\.}[[:space:]]*\|" "$isa" 2>/dev/null >> "$raw" || true
      done < <(extract_iscs "$body")
    done
  done
  if [ "$found" -eq 0 ]; then
    rm -f "$raw"
    return 1
  fi
  extract_paths "$raw" | uniq_lines
  rm -f "$raw"
}

# Empreinte de l'état coché/décoché des ISC de la feature (indépendante des
# chemins de code). Sort des lignes "<ISC-id><TAB><x| >" : utilisée par
# cmd_hash pour qu'un PASS en cache ne soit jamais réutilisé si une case de
# la feature a changé, même quand aucun fichier de code n'a bougé.
feature_isc_states() {
  local isa=$1 wanted=$2
  local -a sources=()
  local s
  while IFS= read -r s; do [ -n "$s" ] && sources+=("$s"); done < <(feature_set "$wanted")
  [ "${#sources[@]}" -gt 0 ] || return 1

  local tmp
  tmp=$(new_tmpdir)
  parse_features "$isa" "$tmp/feat"
  [ -s "$tmp/feat/index.tsv" ] || parse_claims_fallback "$isa" "$tmp/feat"

  local id name body
  local -a ids=() names=()
  while IFS=$'\t' read -r id name; do
    ids+=("$id"); names+=("$name")
  done < "$tmp/feat/index.tsv"

  local i found=0
  for i in "${!ids[@]}"; do
    id=${ids[$i]}
    for s in "${sources[@]}"; do
      [ "$id" = "$s" ] || continue
      found=1
      body="$tmp/feat/$id.body"
      [ -f "$body" ] || continue
      awk '
        {
          line = $0
          gsub(/\*\*/, "", line)
          if (line !~ /^[[:space:]]*-[[:space:]]*\[[ xX]\][[:space:]]*(ISC|Bridge)-/) next
          state = (line ~ /^[[:space:]]*-[[:space:]]*\[[xX]\]/) ? "x" : " "
          sub(/^[[:space:]]*-[[:space:]]*\[[ xX]\][[:space:]]*/, "", line)
          if (match(line, /^(ISC|Bridge)-[A-Za-z0-9_.-]+/)) {
            printf "%s\t%s\n", substr(line, RSTART, RLENGTH), state
          }
        }
      ' "$body"
    done
  done
  [ "$found" -eq 1 ] || return 1
}

feature_evidence() {
  local isa=$1 wanted=$2
  local tmp
  tmp=$(new_tmpdir)
  parse_features "$isa" "$tmp/feat"
  [ -s "$tmp/feat/index.tsv" ] || parse_claims_fallback "$isa" "$tmp/feat"
  local id name s
  while IFS=$'\t' read -r id name; do
    while IFS= read -r s; do
      [ "$id" = "$s" ] || continue
      [ -f "$tmp/feat/$id.body" ] || continue
      grep -iE 'preuve|evidence' "$tmp/feat/$id.body" || true
    done < <(feature_set "$wanted")
  done < "$tmp/feat/index.tsv" | extract_paths /dev/stdin | uniq_lines
}

# Construit les groupes (fusion des features < 3 ISC) et expose :
#   G_IDS, G_NAMES, G_ISCS, G_FILES (tableaux globaux)
build_groups() {
  local isa=$1
  local tmp
  tmp=$(new_tmpdir)
  parse_features "$isa" "$tmp/feat"
  [ -s "$tmp/feat/index.tsv" ] || parse_claims_fallback "$isa" "$tmp/feat"

  local -a ids=() names=()
  local id name
  while IFS=$'\t' read -r id name; do
    ids+=("$id"); names+=("$name")
  done < "$tmp/feat/index.tsv"

  G_IDS=(); G_NAMES=(); G_ISCS=(); G_FILES=()
  local pending_id="" pending_name="" pending_iscs="" pending_files="" pending_count=0
  local i iscs count files
  for i in "${!ids[@]}"; do
    id=${ids[$i]}; name=${names[$i]}
    iscs=""
    [ -f "$tmp/feat/$id.body" ] && iscs=$(extract_iscs "$tmp/feat/$id.body")
    count=$(printf '%s\n' "$iscs" | awk 'NF{n++} END{print n+0}')
    files=""
    [ -f "$tmp/feat/$id.body" ] && files=$(extract_paths "$tmp/feat/$id.body")
    # Test Strategy : les lignes de cette feature portent souvent le chemin du test.
    local isc
    while IFS= read -r isc; do
      [ -n "$isc" ] || continue
      files=$(printf '%s\n%s\n' "$files" "$(grep -E "^[[:space:]]*\|[[:space:]]*${isc//./\\.}[[:space:]]*\|" "$isa" 2>/dev/null || true)" | extract_paths /dev/stdin)
    done <<< "$iscs"
    files=$(printf '%s\n' "$files" | uniq_lines)

    if [ "$count" -ge 3 ]; then
      if [ -n "$pending_id" ]; then
        id="$pending_id+$id"
        name="$pending_name / $name"
        iscs=$(printf '%s\n%s\n' "$pending_iscs" "$iscs" | uniq_lines)
        files=$(printf '%s\n%s\n' "$pending_files" "$files" | uniq_lines)
        pending_id=""; pending_name=""; pending_iscs=""; pending_files=""; pending_count=0
      fi
      G_IDS+=("$id"); G_NAMES+=("$name"); G_ISCS+=("$iscs"); G_FILES+=("$files")
    else
      if [ "${#G_IDS[@]}" -gt 0 ]; then
        local j=$((${#G_IDS[@]} - 1))
        G_IDS[j]="${G_IDS[j]}+$id"
        G_NAMES[j]="${G_NAMES[j]} / $name"
        G_ISCS[j]=$(printf '%s\n%s\n' "${G_ISCS[j]}" "$iscs" | uniq_lines)
        G_FILES[j]=$(printf '%s\n%s\n' "${G_FILES[j]}" "$files" | uniq_lines)
      else
        if [ -n "$pending_id" ]; then
          pending_id="$pending_id+$id"
          pending_name="$pending_name / $name"
          pending_iscs=$(printf '%s\n%s\n' "$pending_iscs" "$iscs" | uniq_lines)
          pending_files=$(printf '%s\n%s\n' "$pending_files" "$files" | uniq_lines)
          pending_count=$((pending_count + count))
        else
          pending_id="$id"; pending_name="$name"; pending_iscs="$iscs"; pending_files="$files"; pending_count=$count
        fi
      fi
    fi
  done
  if [ -n "$pending_id" ]; then
    if [ "${#G_IDS[@]}" -gt 0 ]; then
      local j=$((${#G_IDS[@]} - 1))
      G_IDS[j]="${G_IDS[j]}+$pending_id"
      G_NAMES[j]="${G_NAMES[j]} / $pending_name"
      G_ISCS[j]=$(printf '%s\n%s\n' "${G_ISCS[j]}" "$pending_iscs" | uniq_lines)
      G_FILES[j]=$(printf '%s\n%s\n' "${G_FILES[j]}" "$pending_files" | uniq_lines)
    else
      G_IDS+=("$pending_id"); G_NAMES+=("$pending_name"); G_ISCS+=("$pending_iscs"); G_FILES+=("$pending_files")
    fi
  fi

  # Une fusion peut laisser un groupe < 3 : on le fusionne encore avec un voisin.
  local changed=1
  while [ "$changed" -eq 1 ] && [ "${#G_IDS[@]}" -gt 1 ]; do
    changed=0
    for i in "${!G_IDS[@]}"; do
      count=$(printf '%s\n' "${G_ISCS[i]}" | awk 'NF{n++} END{print n+0}')
      [ "$count" -lt 3 ] || continue
      if [ "$i" -gt 0 ]; then
        j=$((i - 1))
      else
        j=$((i + 1))
      fi
      G_IDS[j]="${G_IDS[j]}+${G_IDS[i]}"
      G_NAMES[j]="${G_NAMES[j]} / ${G_NAMES[i]}"
      G_ISCS[j]=$(printf '%s\n%s\n' "${G_ISCS[j]}" "${G_ISCS[i]}" | uniq_lines)
      G_FILES[j]=$(printf '%s\n%s\n' "${G_FILES[j]}" "${G_FILES[i]}" | uniq_lines)
      unset 'G_IDS[i]' 'G_NAMES[i]' 'G_ISCS[i]' 'G_FILES[i]'
      G_IDS=("${G_IDS[@]}"); G_NAMES=("${G_NAMES[@]}"); G_ISCS=("${G_ISCS[@]}"); G_FILES=("${G_FILES[@]}")
      changed=1
      break
    done
  done
}

print_list_text() {
  local i iscs files
  for i in "${!G_IDS[@]}"; do
    iscs=$(printf '%s\n' "${G_ISCS[i]}" | paste -sd, -)
    files=$(printf '%s\n' "${G_FILES[i]}" | paste -sd, -)
    printf '%s\t%s\t%s\t%s\n' "${G_IDS[i]}" "${G_NAMES[i]}" "$iscs" "$files"
  done
}

print_list_json() {
  local isa=$1 i first=1
  printf '{"isa":"%s","features":[' "$(json_escape "$isa")"
  for i in "${!G_IDS[@]}"; do
    [ "$first" -eq 1 ] || printf ','
    first=0
    printf '{"id":"%s","name":"%s","iscs":' \
      "$(json_escape "${G_IDS[i]}")" "$(json_escape "${G_NAMES[i]}")"
    printf '%s\n' "${G_ISCS[i]}" | json_array
    printf ',"files":'
    printf '%s\n' "${G_FILES[i]}" | json_array
    printf ',"isc_count":%s}' "$(printf '%s\n' "${G_ISCS[i]}" | awk 'NF{n++} END{print n+0}')"
  done
  printf ']}\n'
}

cmd_list() {
  local isa="" json=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --json) json=1; shift ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  build_groups "$isa"
  if [ "$json" -eq 1 ]; then print_list_json "$isa"; else print_list_text; fi
}

cmd_extract() {
  local isa="" feature="" format=text
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) [ "$#" -ge 2 ] || die "--feature sans valeur"; feature=$2; shift 2 ;;
      --format) [ "$#" -ge 2 ] || die "--format sans valeur"; format=$2; shift 2 ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  [ -n "$feature" ] || die "--feature requis"

  local tmp
  tmp=$(new_tmpdir)
  parse_features "$isa" "$tmp/feat"
  [ -s "$tmp/feat/index.tsv" ] || parse_claims_fallback "$isa" "$tmp/feat"

  local -a wanted=()
  local s
  while IFS= read -r s; do [ -n "$s" ] && wanted+=("$s"); done < <(feature_set "$feature")
  local id name found=0
  local -a out_ids=() out_names=() out_iscs=() out_files=()
  while IFS=$'\t' read -r id name; do
    for s in "${wanted[@]}"; do
      [ "$id" = "$s" ] || continue
      found=1
      out_ids+=("$id"); out_names+=("$name")
      out_iscs+=("$(extract_iscs "$tmp/feat/$id.body")")
      out_files+=("$(feature_files "$isa" "$id")")
    done
  done < "$tmp/feat/index.tsv"
  [ "$found" -eq 1 ] || die "feature absente de l'ISA : $feature"

  if [ "$format" = json ]; then
    printf '{'
    printf '"feature":"%s","blocks":[' "$(json_escape "$feature")"
    local i first=1
    for i in "${!out_ids[@]}"; do
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '{"id":"%s","name":"%s","iscs":' \
        "$(json_escape "${out_ids[$i]}")" "$(json_escape "${out_names[$i]}")"
      printf '%s\n' "${out_iscs[$i]}" | json_array
      printf ',"files":'
      printf '%s\n' "${out_files[$i]}" | json_array
      printf ',"body":"%s"}' "$(json_escape "$(cat "$tmp/feat/${out_ids[$i]}.body")")"
    done
    printf ']}\n'
    return 0
  fi

  local i
  for i in "${!out_ids[@]}"; do
    printf '### %s · %s\n' "${out_ids[$i]}" "${out_names[$i]}"
    cat "$tmp/feat/${out_ids[$i]}.body"
    printf '\n'
  done
}

cmd_files() {
  local isa="" feature=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) [ "$#" -ge 2 ] || die "--feature sans valeur"; feature=$2; shift 2 ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  [ -n "$feature" ] || die "--feature requis"
  feature_files "$isa" "$feature"
}

cmd_evidence() {
  local isa="" feature=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) [ "$#" -ge 2 ] || die "--feature sans valeur"; feature=$2; shift 2 ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  [ -n "$feature" ] || die "--feature requis"
  feature_evidence "$isa" "$feature"
}

# Commandes de test déclarées par la feature dans l'ISA : champ `tool:` du corps
# et colonne outil de la table Test Strategy pour ses ISC. Filtre la liste
# blanche stricte (validate_test_cmd, source unique partagée avec
# opencode/verify-raw-tests.sh) et refuse toute construction shell non sûre.

feature_test_cmds() {
  local isa_file=$1 target_feature=$2
  local -a source_ids=()
  local s
  while IFS= read -r s; do [ -n "$s" ] && source_ids+=("$s"); done < <(feature_set "$target_feature")
  [ "${#source_ids[@]}" -gt 0 ] || return 1

  local tmp
  tmp=$(new_tmpdir)
  parse_features "$isa_file" "$tmp/feat"
  [ -s "$tmp/feat/index.tsv" ] || parse_claims_fallback "$isa_file" "$tmp/feat"

  local raw
  raw=$(new_tmpfile)
  local id body isc
  local -a ids=()
  while IFS=$'\t' read -r id _; do
    ids+=("$id")
  done < "$tmp/feat/index.tsv"

  local i found=0
  for i in "${!ids[@]}"; do
    id=${ids[$i]}
    for s in "${source_ids[@]}"; do
      [ "$id" = "$s" ] || continue
      found=1
      body="$tmp/feat/$id.body"
      [ -f "$body" ] || continue
      awk '
        {
          line = $0
          if (match(line, /tool:[[:space:]]+/)) {
            cmd = substr(line, RSTART + RLENGTH)
            sub(/[[:space:]]*[·•|].*$/, "", cmd)
            sub(/[[:space:]]*[),;]+$/, "", cmd)
            sub(/^[[:space:]]+|[[:space:]]+$/, "", cmd)
            if (cmd != "") print cmd
          }
        }
      ' "$body" >> "$raw"
      while IFS= read -r isc; do
        [ -n "$isc" ] || continue
        awk -F'|' -v id="$isc" '
          BEGIN { isc_col = 2; tool_col = 6 }
          {
            for (i = 1; i <= NF; i++) {
              gsub(/^[[:space:]]+|[[:space:]]+$/, "", $i)
              gsub(/\*\*/, "", $i)
            }
            # En-tête : repère isc/id et tool (ordre libre, tuyau initial optionnel).
            hdr_isc = 0; hdr_tool = 0
            for (i = 1; i <= NF; i++) {
              low = tolower($i)
              if (low == "isc" || low == "id") hdr_isc = i
              if (low == "tool") hdr_tool = i
            }
            if (hdr_isc && hdr_tool) { isc_col = hdr_isc; tool_col = hdr_tool }
            if (NF < isc_col || NF < tool_col) next
            if ($isc_col != id) next
            cmd = $tool_col
            if (cmd != "" && cmd != "tool") print cmd
          }
        ' "$isa_file" >> "$raw" || true
      done < <(extract_iscs "$body")
    done
  done
  [ "$found" -eq 1 ] || { rm -f "$raw"; return 1; }

  local cmd
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    validate_test_cmd "$cmd" || continue
    printf '%s\n' "$cmd"
  done < <(uniq_lines < "$raw")
  rm -f "$raw"
}

# --repo est accepté (rétrocompatibilité avec les appels existants) mais
# non utilisé : test-cmds est en lecture seule et ne résout pas de dépôt.
cmd_test_cmds() {
  local isa="" feature="" repo=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) [ "$#" -ge 2 ] || die "--feature sans valeur"; feature=$2; shift 2 ;;
      --repo) [ "$#" -ge 2 ] || die "--repo sans valeur"; repo=$2; shift 2 ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  [ -n "$feature" ] || die "--feature requis"
  if [ -n "$repo" ] && [ ! -d "$repo" ]; then die "--repo introuvable"; fi
  feature_test_cmds "$isa" "$feature"
}

# Tous les ISC de la feature sont des preuves humaines / hors CI :
# marqueur [scope:human — raison] sur la ligne ou le titre ### (même sémantique
# que human-tick-pr.sh / IsaFeatures.parseScopeTag), ou preuve HUMAIN signée
# [human-sig:hmac-sha256:…]. Lecture seule : ne coche jamais rien.
feature_human_only() {
  local isa=$1 feature=$2
  local -a sources=()
  local s
  while IFS= read -r s; do [ -n "$s" ] && sources+=("$s"); done < <(feature_set "$feature")
  [ "${#sources[@]}" -gt 0 ] || { printf 'BLOCK feature absente\n'; return 1; }

  local tmp
  tmp=$(new_tmpdir)
  parse_features "$isa" "$tmp/feat"
  [ -s "$tmp/feat/index.tsv" ] || parse_claims_fallback "$isa" "$tmp/feat"

  local id name body found=0
  local -a ids=() names=()
  while IFS=$'\t' read -r id name; do
    ids+=("$id"); names+=("$name")
  done < "$tmp/feat/index.tsv"

  local raw_iscs
  raw_iscs=$(new_tmpfile)
  local i
  for i in "${!ids[@]}"; do
    id=${ids[$i]}
    for s in "${sources[@]}"; do
      [ "$id" = "$s" ] || continue
      found=1
      body="$tmp/feat/$id.body"
      [ -f "$body" ] || continue
      extract_iscs "$body" >> "$raw_iscs"
    done
  done
  [ "$found" -eq 1 ] || { rm -f "$raw_iscs"; printf 'BLOCK feature absente\n'; return 1; }

  # Kind de chaque claim sur l'ISA entière : marqueur sur la ligne ou sur le
  # titre ### du bloc (aligné human-tick-pr.sh / IsaFeatures.parseScopeTag).
  local raw_kinds
  raw_kinds=$(new_tmpfile)
  awk '
    function scope_kind(str,   tag, kind, rest, reason) {
      if (match(str, /\[scope:[[:space:]]*[A-Za-z0-9_-]+[[:space:]]*[—–-][[:space:]]*[^\]]+\]/) == 0)
        return ""
      tag = substr(str, RSTART, RLENGTH)
      sub(/^\[scope:[[:space:]]*/, "", tag)
      sub(/\]$/, "", tag)
      if (match(tag, /^[A-Za-z0-9_-]+/) == 0) return ""
      kind = tolower(substr(tag, RSTART, RLENGTH))
      rest = substr(tag, RSTART + RLENGTH)
      sub(/^[[:space:]]+/, "", rest)
      if (match(rest, /^[—–-]/) == 0) return ""
      reason = substr(rest, RSTART + RLENGTH)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", reason)
      if (length(reason) < 3) return ""
      return kind
    }
    BEGIN { fence=0; block_kind="" }
    /^```|^~~~/ { fence = !fence; next }
    fence { next }
    /^###[[:space:]]/ { block_kind = scope_kind($0); next }
    /^#{1,2}[[:space:]]/ { block_kind = ""; next }
    {
      line = $0
      gsub(/\*\*/, "", line)
      if (line !~ /^[[:space:]]*-[[:space:]]*\[[ xX]\][[:space:]]*(ISC|Bridge)-/) next
      own = scope_kind($0)
      kind = (own != "") ? own : block_kind
      rest = line
      sub(/^[[:space:]]*-[[:space:]]*\[[ xX]\][[:space:]]*/, "", rest)
      if (match(rest, /^(ISC|Bridge)-[A-Za-z0-9_.-]+/)) {
        printf "%s\t%s\n", substr(rest, RSTART, RLENGTH), kind
      }
    }
  ' "$isa" > "$raw_kinds"

  local total=0 human=0 isc kind
  local -a non_human=()
  while IFS= read -r isc; do
    [ -n "$isc" ] || continue
    total=$((total + 1))
    kind=$(awk -F'\t' -v id="$isc" '$1 == id { print $2; exit }' "$raw_kinds")
    if [ "$kind" = "human" ] || grep -Eq -- "^[[:space:]]*-[[:space:]]*(\[[xX]\][[:space:]]*)?(\*\*)?${isc}(\*\*)?[[:space:]]*:?.*\[human-sig:hmac-sha256:[0-9a-fA-F]{8,}\]" "$isa" 2>/dev/null; then
      human=$((human + 1))
    else
      non_human+=("$isc")
    fi
  done < <(uniq_lines < "$raw_iscs")
  rm -f "$raw_iscs" "$raw_kinds"

  if [ "$total" -eq 0 ]; then
    printf 'BLOCK aucun ISC dans la feature\n'
    return 1
  fi
  if [ "$human" -eq "$total" ]; then
    printf 'PASS\n'
    return 0
  fi
  printf 'BLOCK ISC hors preuve humaine : %s\n' "$(printf '%s ' "${non_human[@]}" | sed 's/[[:space:]]*$//')"
  return 1
}

cmd_human_only() {
  local isa="" feature=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) [ "$#" -ge 2 ] || die "--feature sans valeur"; feature=$2; shift 2 ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  [ -n "$feature" ] || die "--feature requis"
  feature_human_only "$isa" "$feature"
}

cmd_hash() {
  local isa="" feature="" repo=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) [ "$#" -ge 2 ] || die "--feature sans valeur"; feature=$2; shift 2 ;;
      --repo) [ "$#" -ge 2 ] || die "--repo sans valeur"; repo=$2; shift 2 ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  [ -n "$feature" ] || die "--feature requis"
  [ -n "$repo" ] && [ -d "$repo" ] || die "--repo requis"

  local repo_abs out
  repo_abs=$(cd "$repo" && pwd -P)
  out=$(new_tmpfile)

  local p blob
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    # hash-object avec un chemin relatif au dépôt (jamais $repo/$p avec -C,
    # qui produirait un double préfixe quand --repo est relatif).
    if [ -f "$repo_abs/$p" ]; then
      blob=$(git -C "$repo_abs" hash-object -- "$p" 2>/dev/null || true)
      if [ -n "$blob" ]; then
        printf '%s\t%s\n' "$p" "$blob" >> "$out"
        continue
      fi
    fi
    if blob=$(git -C "$repo_abs" rev-parse --verify --quiet "HEAD:$p" 2>/dev/null); then
      printf '%s\t%s\n' "$p" "$blob" >> "$out"
    fi
  done < <(feature_files "$isa" "$feature")

  # Empreinte des cases ISC de la feature : jamais de PASS en cache réutilisé
  # si une case a bougé, même sans changement de fichier de code.
  local isc state
  while IFS=$'\t' read -r isc state; do
    [ -n "$isc" ] || continue
    printf 'progress:%s\t%s\n' "$isc" "$state" >> "$out"
  done < <(feature_isc_states "$isa" "$feature" 2>/dev/null || true)

  if [ -s "$out" ]; then
    sort -u "$out" | sha256sum | awk '{print $1}'
  else
    printf '' | sha256sum | awk '{print $1}'
  fi
}

changed_files() {
  local repo=$1 base=$2
  git -C "$repo" diff --name-only "$base...HEAD" 2>/dev/null || git -C "$repo" diff --name-only "$base" 2>/dev/null || true
}

cmd_changed() {
  local isa="" feature="" repo="" base=main
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) [ "$#" -ge 2 ] || die "--feature sans valeur"; feature=$2; shift 2 ;;
      --repo) [ "$#" -ge 2 ] || die "--repo sans valeur"; repo=$2; shift 2 ;;
      --base) [ "$#" -ge 2 ] || die "--base sans valeur"; base=$2; shift 2 ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  [ -n "$feature" ] || die "--feature requis"
  [ -n "$repo" ] && [ -d "$repo" ] || die "--repo requis"

  local files changed
  files=$(printf '%s\n%s\n' \
    "$(feature_files "$isa" "$feature" || true)" \
    "$(feature_evidence "$isa" "$feature" || true)" | uniq_lines)
  if [ -z "$files" ]; then
    # Aucun fichier mappé : on ne peut pas prouver l'absence de changement,
    # donc on vérifie (jamais de PASS implicite).
    return 0
  fi
  changed=$(changed_files "$repo" "$base")
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if printf '%s\n' "$changed" | grep -Fxq -- "$f"; then
      return 0
    fi
  done <<< "$files"
  return 1
}

cmd_filter() {
  local isa="" repo="" base=main cache="" role="" json=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo) [ "$#" -ge 2 ] || die "--repo sans valeur"; repo=$2; shift 2 ;;
      --base) [ "$#" -ge 2 ] || die "--base sans valeur"; base=$2; shift 2 ;;
      --cache-dir) [ "$#" -ge 2 ] || die "--cache-dir sans valeur"; cache=$2; shift 2 ;;
      --role) [ "$#" -ge 2 ] || die "--role sans valeur"; role=$2; shift 2 ;;
      --json) json=1; shift ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  [ -n "$repo" ] && [ -d "$repo" ] || die "--repo requis"

  build_groups "$isa"
  local i hash verdict
  local -a sel_ids=() sel_names=() sel_iscs=() sel_files=()
  local -a cached_ids=()
  for i in "${!G_IDS[@]}"; do
    hash=$(cmd_hash "$isa" --feature "${G_IDS[i]}" --repo "$repo")
    verdict=""
    if [ -n "$cache" ] && [ -n "$role" ] && [ -x "$(dirname "$0")/verify-verdict.sh" ]; then
      verdict=$("$(dirname "$0")/verify-verdict.sh" get --cache-dir "$cache" \
        --isa "$isa" --feature "${G_IDS[i]}" --role "$role" --files-hash "$hash" 2>/dev/null || true)
    fi
    if [ "$verdict" = PASS ]; then
      cached_ids+=("${G_IDS[i]}")
      continue
    fi
    if cmd_changed "$isa" --feature "${G_IDS[i]}" --repo "$repo" --base "$base"; then
      sel_ids+=("${G_IDS[i]}"); sel_names+=("${G_NAMES[i]}")
      sel_iscs+=("${G_ISCS[i]}"); sel_files+=("${G_FILES[i]}")
    fi
  done

  if [ "$json" -eq 1 ]; then
    printf '{"isa":"%s","selected":[' "$(json_escape "$isa")"
    local first=1
    for i in "${!sel_ids[@]}"; do
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '{"id":"%s","name":"%s","iscs":' \
        "$(json_escape "${sel_ids[$i]}")" "$(json_escape "${sel_names[$i]}")"
      printf '%s\n' "${sel_iscs[$i]}" | json_array
      printf ',"files":'
      printf '%s\n' "${sel_files[$i]}" | json_array
      printf '}'
    done
    printf '],"cached":['
    first=1
    for i in "${!cached_ids[@]}"; do
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '"%s"' "$(json_escape "${cached_ids[$i]}")"
    done
    printf ']}\n'
    return 0
  fi

  for i in "${!sel_ids[@]}"; do
    printf '%s\t%s\t%s\n' "${sel_ids[$i]}" "${sel_names[$i]}" \
      "$(printf '%s\n' "${sel_iscs[$i]}" | paste -sd, -)"
  done
  for i in "${!cached_ids[@]}"; do
    printf 'CACHE\t%s\tPASS réutilisé\n' "${cached_ids[$i]}"
  done
}

main() {
  local cmd=${1-}
  [ -n "$cmd" ] || usage
  shift || true
  case "$cmd" in
    list) cmd_list "$@" ;;
    extract) cmd_extract "$@" ;;
    files) cmd_files "$@" ;;
    evidence) cmd_evidence "$@" ;;
    test-cmds) cmd_test_cmds "$@" ;;
    human-only) cmd_human_only "$@" ;;
    hash) cmd_hash "$@" ;;
    changed) cmd_changed "$@" ;;
    filter) cmd_filter "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
