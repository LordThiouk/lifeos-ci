#!/usr/bin/env bash
# Découpe un ISA en features vérifiables, sans modèle.
#
#   opencode/isa-features.sh list <isa> [--json]
#   opencode/isa-features.sh extract <isa> --feature <id> [--format text|json]
#   opencode/isa-features.sh files <isa> --feature <id>
#   opencode/isa-features.sh evidence <isa> --feature <id>
#   opencode/isa-features.sh test-cmds <isa> --feature <id> [--repo <dir>] [--also <md>]…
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
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//' >&2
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
  # jsonl avant json : sinon `<probes.jsonl>` est tronqué en `probes.json`.
  grep -oE '([A-Za-z0-9_.@-]+/)+[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|jsonl|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)|[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|jsonl|json|xml|plist|gradle|properties|sh|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)' "$file" 2>/dev/null \
    | tr -d '`' \
    | sed -E 's/[),;:<>]+$//' \
    | sed -E 's/^[<]+//' \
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
      # Comme extract_iscs / max-global-preflight-gate : ** optionnels autour de l'id
      # (`- [x] **ISC-3** — …`). Sinon aucune ligne progress → hash vide e3b0c442…
      # quand les chemins ne hashent pas non plus.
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

# Vrai si le chemin ressemble à un fichier de test (générique, pas métier).
is_test_path() {
  local p=$1 base
  base=$(basename "$p")
  case "$p" in
    */tests/*|*/test/*) return 0 ;;
  esac
  case "$base" in
    test_*.py|*_test.py|*_test.dart|test_*.dart) return 0 ;;
  esac
  return 1
}

# Résout un chemin de test relatif / bare contre le dépôt et les siblings connus.
# Args : <path> <repo> [sibling paths...]
resolve_test_path() {
  local p=$1 repo=$2
  shift 2 || true
  local found cand dir s
  case "$p" in
    */*)
      printf '%s\n' "$p"
      return 0
      ;;
  esac
  # Nom nu (ex. test_foo.py) : chercher sous repo, sinon coller au dir des siblings.
  if [ -n "$repo" ] && [ -d "$repo" ]; then
    found=$(git -C "$repo" ls-files -- "$p" "*/$p" 2>/dev/null | head -n 1 || true)
    if [ -z "$found" ]; then
      found=$(git -C "$repo" ls-tree -r --name-only HEAD 2>/dev/null \
        | grep -E "(^|/)${p}$" | head -n 1 || true)
    fi
    if [ -n "$found" ]; then
      printf '%s\n' "$found"
      return 0
    fi
  fi
  for s in "$@"; do
    case "$s" in
      */*)
        dir=$(dirname "$s")
        cand="$dir/$p"
        if [ -n "$repo" ] && git -C "$repo" cat-file -e "HEAD:$cand" 2>/dev/null; then
          printf '%s\n' "$cand"
          return 0
        fi
        # sans repo : premier sibling dir (fixtures)
        printf '%s\n' "$cand"
        return 0
        ;;
    esac
  done
  printf '%s\n' "$p"
}

# Normalise un chemin pytest contre le dépôt (et indices --directory).
# - existe tel quel → inchangé
# - `tests/…` + hint/proj → `proj/tests/…` si le fichier y est
# - sinon cherche `*/tests/…` dans le dépôt
# Retourne 1 si --repo est posé et aucun fichier réel (chemin fantôme / prose).
normalize_pytest_path_in_repo() {
  local p=$1 repo=$2
  shift 2 || true
  local hint found cand
  if [ -z "$repo" ] || [ ! -d "$repo" ]; then
    printf '%s\n' "$p"
    return 0
  fi
  # Objet git HEAD d'abord (pas le working tree agent).
  if git -C "$repo" cat-file -e "HEAD:$p" 2>/dev/null; then
    printf '%s\n' "$p"
    return 0
  fi
  for hint in "$@"; do
    [ -n "$hint" ] || continue
    case "$p" in
      tests/*|test/*)
        cand="$hint/$p"
        if git -C "$repo" cat-file -e "HEAD:$cand" 2>/dev/null; then
          printf '%s\n' "$cand"
          return 0
        fi
        ;;
    esac
  done
  case "$p" in
    tests/*|test/*)
      found=$(git -C "$repo" ls-files -- "*/$p" 2>/dev/null | head -n 1 || true)
      if [ -z "$found" ]; then
        found=$(git -C "$repo" ls-tree -r --name-only HEAD 2>/dev/null \
          | grep -E "/${p}$|^${p}$" | head -n 1 || true)
      fi
      if [ -n "$found" ]; then
        printf '%s\n' "$found"
        return 0
      fi
      return 1
      ;;
  esac
  # Chemin déjà préfixé mais absent → fantôme
  return 1
}

# Émet une cmd seulement si la liste blanche verify-raw-tests l'accepte.
emit_safe_test_cmd() {
  local c=$1
  local vrt
  vrt="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/verify-raw-tests.sh"
  [ -f "$vrt" ] || return 0
  bash "$vrt" validate-cmd "$c" >/dev/null 2>&1 || return 0
  printf '%s\n' "$c"
}

# Répertoire uv/pyproject pour un chemin sous --repo (remonte les parents).
# Ex. tools/sub/tests/foo.py → tools/sub (pas le 1er segment seul),
# sinon « Failed to spawn: pytest ». Préfère l'arbre git HEAD (pas working tree).
uv_project_dir_for_path() {
  local p=$1 repo=$2
  local d
  [ -n "$repo" ] && [ -d "$repo" ] || return 1
  d=$(dirname "$p")
  while [ -n "$d" ] && [ "$d" != "." ] && [ "$d" != "/" ]; do
    if git -C "$repo" cat-file -e "HEAD:$d/pyproject.toml" 2>/dev/null \
       || git -C "$repo" cat-file -e "HEAD:$d/uv.lock" 2>/dev/null \
       || [ -f "$repo/$d/pyproject.toml" ] || [ -f "$repo/$d/uv.lock" ]; then
      printf '%s\n' "$d"
      return 0
    fi
    case "$d" in
      */*) d=${d%/*} ;;
      *) break ;;
    esac
  done
  return 1
}

# Commandes de test mécaniques pour verify-raw-tests (lignes verify-test-cmd).
# Sources :
#   1) champ `tool:` du corps de feature + colonne tool du Test Strategy (ISC)
#   2) chemins de tests cités dans le corps / preuves de la feature
#   3) section ## Verification de l'ISA pour les ISC de la feature
#   4) fichiers --also (ex. prompt verify) : chemins de tests cités
# Ne garde que les runners reconnus (pytest, flutter test, bun/npm/… test…).
# Options via variables : FEATURE_TEST_CMDS_ALSO (paths séparés par :) ;
# FEATURE_TEST_CMDS_REPO (dépôt cible pour résoudre les noms nus).
feature_test_cmds() {
  local isa=$1 wanted=$2
  local -a sources=()
  local s
  while IFS= read -r s; do [ -n "$s" ] && sources+=("$s"); done < <(feature_set "$wanted")
  [ "${#sources[@]}" -gt 0 ] || return 1

  local tmp
  tmp=$(new_tmpdir)
  parse_features "$isa" "$tmp/feat"
  [ -s "$tmp/feat/index.tsv" ] || parse_claims_fallback "$isa" "$tmp/feat"

  local raw proof_paths
  raw=$(new_tmpfile)
  proof_paths=$(new_tmpfile)
  local id body isc
  local -a ids=() feature_iscs=()
  while IFS=$'\t' read -r id _; do
    ids+=("$id")
  done < "$tmp/feat/index.tsv"

  local i found=0
  for i in "${!ids[@]}"; do
    id=${ids[$i]}
    for s in "${sources[@]}"; do
      [ "$id" = "$s" ] || continue
      found=1
      body="$tmp/feat/$id.body"
      [ -f "$body" ] || continue
      # Chemins de tests cités dans le corps (preuves, backticks, etc.)
      extract_paths "$body" >> "$proof_paths" || true
      # `· tool: <cmd> ·` ou `tool: <cmd>` en fin de ligne de claim
      awk '
        {
          line = $0
          if (match(line, /tool:[[:space:]]+/)) {
            cmd = substr(line, RSTART + RLENGTH)
            sub(/[[:space:]]*[·•].*$/, "", cmd)
            sub(/[[:space:]]*\|.*$/, "", cmd)
            sub(/[[:space:]]+$/, "", cmd)
            if (cmd != "") print cmd
          }
        }
      ' "$body" >> "$raw"
      while IFS= read -r isc; do
        [ -n "$isc" ] || continue
        feature_iscs+=("$isc")
        # Colonne tool du Test Strategy (5e cellule)
        awk -F'|' -v id="$isc" '
          {
            for (i = 1; i <= NF; i++) gsub(/^[[:space:]]+|[[:space:]]+$/, "", $i)
            if (NF < 6) next
            if ($2 != id) next
            cmd = $6
            if (cmd != "" && cmd != "tool") print cmd
          }
        ' "$isa" >> "$raw" || true
      done < <(extract_iscs "$body")
    done
  done
  [ "$found" -eq 1 ] || { rm -f "$raw" "$proof_paths"; return 1; }

  # ## Verification : lignes ancrées aux ISC de la feature (preuves rejouées).
  if [ "${#feature_iscs[@]}" -gt 0 ]; then
    awk -v ids="$(printf '%s\n' "${feature_iscs[@]}")" '
      BEGIN {
        n = split(ids, a, "\n")
        for (i = 1; i <= n; i++) if (a[i] != "") want[a[i]] = 1
        in_v = 0
      }
      /^##[ \t]+Verification[ \t]*$/ { in_v = 1; next }
      in_v && /^##[ \t]+/ { in_v = 0 }
      in_v {
        for (id in want) if (index($0, id) > 0) { print; next }
      }
    ' "$isa" >> "$proof_paths" || true
  fi

  # Fichiers additionnels (prompt verify, etc.)
  local also_file
  if [ -n "${FEATURE_TEST_CMDS_ALSO:-}" ]; then
    IFS=':'
    # shellcheck disable=SC2086
    for also_file in $FEATURE_TEST_CMDS_ALSO; do
      IFS=$' \t\n'
      [ -n "$also_file" ] && [ -f "$also_file" ] || continue
      extract_paths "$also_file" >> "$proof_paths" || true
      # Commandes pytest / flutter explicites dans le prompt
      awk '
        {
          line = $0
          if (match(line, /(uv[[:space:]]+run[[:space:]]+)?pytest[[:space:]][^`]+/)) {
            print substr(line, RSTART, RLENGTH)
          }
          if (match(line, /flutter[[:space:]]+test[[:space:]][^`]+/)) {
            print substr(line, RSTART, RLENGTH)
          }
        }
      ' "$also_file" >> "$raw" || true
    done
    IFS=$' \t\n'
  fi

  # Filtre runners + dédup ; agrège les chemins pytest en une commande.
  local -a pytest_paths=() other_cmds=() dart_paths=() dir_hints=()
  local cmd path hint leftover
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    # shellcheck disable=SC2016  # filtre littéral $ ` — pas d'expansion voulue
    # Métacaractères / injections : refusés avant agrégation (liste blanche finale aussi).
    if [[ "$cmd" == *';'* || "$cmd" == *'&'* || "$cmd" == *'|'* \
       || "$cmd" == *'$'* || "$cmd" == *'`'* || "$cmd" == *'<'* \
       || "$cmd" == *'>'* || "$cmd" == *'('* || "$cmd" == *')'* ]]; then
      continue
    fi
    if printf '%s' "$cmd" | grep -Eq '(^|[[:space:]])(uv[[:space:]]+run[[:space:]]+)?pytest([[:space:]]|$)'; then
      # Conserver --directory des tool: (sinon tests/… perd le projet api/).
      if printf '%s' "$cmd" | grep -Eq -- '--directory[[:space:]]+[^[:space:]]+'; then
        hint=$(printf '%s' "$cmd" | sed -nE 's/.*--directory[[:space:]]+([^[:space:]]+).*/\1/p' | head -n1)
        [ -n "$hint" ] && dir_hints+=("$hint")
      fi
      # Extraire les chemins .py de la commande
      while IFS= read -r path; do
        [ -n "$path" ] || continue
        pytest_paths+=("$path")
      done < <(printf '%s\n' "$cmd" | grep -oE '[A-Za-z0-9_./-]+\.py' || true)
      # Sans .py : n'accepter que runner + flags (rejeter prose « pytest dans les logs… »)
      if ! printf '%s\n' "$cmd" | grep -qE '[A-Za-z0-9_./-]+\.py'; then
        leftover=$cmd
        leftover=$(printf '%s' "$leftover" | sed -E 's/\buv[[:space:]]+run[[:space:]]+//g; s/\bpytest\b//g')
        leftover=$(printf '%s' "$leftover" | sed -E 's/[[:space:]]-+[A-Za-z0-9_.=-]+//g')
        leftover=$(printf '%s' "$leftover" | tr -d '[:space:]')
        [ -z "$leftover" ] && other_cmds+=("$cmd")
      fi
    elif printf '%s' "$cmd" | grep -Eq '^(flutter[[:space:]]+test|bun[[:space:]]+test|npm[[:space:]]+test|pnpm[[:space:]]+test|yarn[[:space:]]+test|cargo[[:space:]]+test|go[[:space:]]+test)\b'; then
      if bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/verify-raw-tests.sh" \
           validate-cmd "$cmd" >/dev/null 2>&1; then
        other_cmds+=("$cmd")
      fi
    fi
  done < <(uniq_lines < "$raw")
  rm -f "$raw"

  # Fusionner chemins de tests cités (preuves / Verification / --also).
  # Inclut aussi les noms `test_foo` sans .py s'ils existent sous --repo
  # (ex. Verification « test_unit_a test_unit_b » — seul le fichier compte).
  # Résolution via git HEAD en priorité (évite working tree empoisonné).
  local repo="${FEATURE_TEST_CMDS_REPO:-}"
  local resolved bare
  {
    extract_paths "$proof_paths" || true
    if [ -n "$repo" ] && [ -d "$repo" ]; then
      grep -oE '\btest_[A-Za-z0-9_]+\b' "$proof_paths" 2>/dev/null | while IFS= read -r bare; do
        [ -n "$bare" ] || continue
        case "$bare" in
          *.py) printf '%s\n' "$bare" ;;
          *)
            if git -C "$repo" ls-files -- "$bare.py" "*/$bare.py" 2>/dev/null | grep -q .; then
              printf '%s\n' "$bare.py"
            elif git -C "$repo" ls-tree -r --name-only HEAD 2>/dev/null \
                 | grep -Eq "(^|/)${bare}\\.py$"; then
              printf '%s\n' "$bare.py"
            fi
            ;;
        esac
      done
    fi
  } > "$tmp/proof-paths.list" || true
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    is_test_path "$path" || continue
    case "$path" in
      *.py)
        resolved=$(resolve_test_path "$path" "$repo" "${pytest_paths[@]:-}")
        [ -n "$resolved" ] && pytest_paths+=("$resolved")
        ;;
      *.dart)
        resolved=$(resolve_test_path "$path" "$repo" "${dart_paths[@]:-}")
        [ -n "$resolved" ] && dart_paths+=("$resolved")
        ;;
    esac
  done < <(uniq_lines < "$tmp/proof-paths.list")
  rm -f "$proof_paths"

  if [ "${#dart_paths[@]}" -gt 0 ]; then
    local -a uniq_dart=()
    local seen d2
    for path in "${dart_paths[@]}"; do
      seen=0
      for d2 in "${uniq_dart[@]:-}"; do
        [ "$d2" = "$path" ] && { seen=1; break; }
      done
      [ "$seen" -eq 0 ] && uniq_dart+=("$path")
    done
    if [ "${#uniq_dart[@]}" -gt 0 ]; then
      printf 'flutter test'
      for path in "${uniq_dart[@]}"; do
        printf ' %s' "$path"
      done
      printf '\n'
    fi
  fi

  if [ "${#pytest_paths[@]}" -gt 0 ]; then
    # Dédup + normalisation repo (tests/… ↔ pkg/tests/… ; drop fantômes)
    local -a uniq_py=()
    local seen p2 norm
    local -a hint_uniq=()
    for hint in "${dir_hints[@]:-}"; do
      seen=0
      for p2 in "${hint_uniq[@]:-}"; do
        [ "$p2" = "$hint" ] && { seen=1; break; }
      done
      [ "$seen" -eq 0 ] && hint_uniq+=("$hint")
    done
    for path in "${pytest_paths[@]}"; do
      if ! norm=$(normalize_pytest_path_in_repo "$path" "$repo" "${hint_uniq[@]:-}"); then
        continue
      fi
      [ -n "$norm" ] || continue
      seen=0
      for p2 in "${uniq_py[@]:-}"; do
        [ "$p2" = "$norm" ] && { seen=1; break; }
      done
      [ "$seen" -eq 0 ] && uniq_py+=("$norm")
    done
    # Sans repo : dédup simple (comportement historique des fixtures 13*).
    if [ "${#uniq_py[@]}" -eq 0 ] && [ -z "$repo" ]; then
      for path in "${pytest_paths[@]}"; do
        seen=0
        for p2 in "${uniq_py[@]:-}"; do
          [ "$p2" = "$path" ] && { seen=1; break; }
        done
        [ "$seen" -eq 0 ] && uniq_py+=("$path")
      done
    fi
    # Pas de -q : la porte raw-tests exige « test session starts » + « = N passed ».
    # Avec --repo : après normalisation, grouper par projet (évite mélange
    # tests/… + pkg/tests/… → « Failed to spawn: pytest »).
    # Sans --repo : une seule commande (fixtures 13e : préfixe non commun).
    local proj="" rest strip_ok=1 built
    if [ -n "$repo" ] && [ "${#uniq_py[@]}" -gt 0 ]; then
      local -a groups=() group_paths=()
      local gkey i
      for path in "${uniq_py[@]}"; do
        gkey=_root_
        if gkey=$(uv_project_dir_for_path "$path" "$repo"); then
          :
        else
          # Repli : 1er segment si */tests/* (fixtures / dépôt sans lock)
          gkey=_root_
          case "$path" in
            */tests/*|*/test/*)
              gkey=${path%%/*}
              [ -n "$gkey" ] && [ "$gkey" != "$path" ] || gkey=_root_
              ;;
          esac
        fi
        seen=0
        for i in "${!groups[@]}"; do
          if [ "${groups[$i]}" = "$gkey" ]; then
            group_paths[i]="${group_paths[$i]} $path"
            seen=1
            break
          fi
        done
        if [ "$seen" -eq 0 ]; then
          groups+=("$gkey")
          group_paths+=("$path")
        fi
      done
      for i in "${!groups[@]}"; do
        gkey=${groups[$i]}
        # shellcheck disable=SC2206
        local -a paths=( ${group_paths[$i]} )
        if [ "$gkey" != _root_ ]; then
          built=$(printf 'uv run --directory %s pytest' "$gkey")
          for path in "${paths[@]}"; do
            rest=${path#"$gkey"/}
            built=$(printf '%s %s' "$built" "$rest")
          done
        else
          built=$(printf 'uv run pytest')
          for path in "${paths[@]}"; do
            built=$(printf '%s %s' "$built" "$path")
          done
        fi
        emit_safe_test_cmd "$built"
      done
    elif [ "${#uniq_py[@]}" -gt 0 ]; then
      local first=${uniq_py[0]}
      case "$first" in
        */tests/*|*/test/*)
          proj=${first%%/*}
          [ -n "$proj" ] && [ "$proj" != "$first" ] || strip_ok=0
          ;;
        *) strip_ok=0 ;;
      esac
      if [ "$strip_ok" -eq 1 ]; then
        for path in "${uniq_py[@]}"; do
          case "$path" in
            "$proj"/tests/*|"$proj"/test/*) ;;
            *) strip_ok=0; break ;;
          esac
        done
      fi
      if [ "$strip_ok" -eq 0 ] && [ "${#hint_uniq[@]}" -eq 1 ]; then
        local all_tests=1
        for path in "${uniq_py[@]}"; do
          case "$path" in
            tests/*|test/*) ;;
            *) all_tests=0; break ;;
          esac
        done
        if [ "$all_tests" -eq 1 ]; then
          built=$(printf 'uv run --directory %s pytest' "${hint_uniq[0]}")
          for path in "${uniq_py[@]}"; do
            built=$(printf '%s %s' "$built" "$path")
          done
          emit_safe_test_cmd "$built"
          strip_ok=2
        fi
      fi
      if [ "$strip_ok" -eq 1 ]; then
        built=$(printf 'uv run --directory %s pytest' "$proj")
        for path in "${uniq_py[@]}"; do
          rest=${path#"$proj"/}
          built=$(printf '%s %s' "$built" "$rest")
        done
        emit_safe_test_cmd "$built"
      elif [ "$strip_ok" -eq 0 ]; then
        built=$(printf 'uv run pytest')
        for path in "${uniq_py[@]}"; do
          built=$(printf '%s %s' "$built" "$path")
        done
        emit_safe_test_cmd "$built"
      fi
    fi
  fi
  if [ "${#other_cmds[@]}" -gt 0 ]; then
    while IFS= read -r built; do
      [ -n "$built" ] || continue
      emit_safe_test_cmd "$built"
    done < <(printf '%s\n' "${other_cmds[@]}" | uniq_lines)
  fi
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

cmd_test_cmds() {
  local isa="" feature="" repo="" also=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) [ "$#" -ge 2 ] || die "--feature sans valeur"; feature=$2; shift 2 ;;
      --repo) [ "$#" -ge 2 ] || die "--repo sans valeur"; repo=$2; shift 2 ;;
      --also)
        [ "$#" -ge 2 ] || die "--also sans valeur"
        if [ -n "$also" ]; then also="$also:$2"; else also=$2; fi
        shift 2
        ;;
      -*) die "option inconnue : $1" ;;
      *) [ -z "$isa" ] || die "ISA en double"; isa=$1; shift ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "ISA introuvable"
  [ -n "$feature" ] || die "--feature requis"
  FEATURE_TEST_CMDS_REPO=$repo FEATURE_TEST_CMDS_ALSO=$also \
    feature_test_cmds "$isa" "$feature"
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

  local out
  out=$(new_tmpfile)
  
  local p blob
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    # `git -C "$repo"` se place dans le dépôt : le chemin passé à hash-object
    # doit être relatif à ce dépôt (`$p`), jamais `$repo/$p` (sinon double
    # préfixe `target/target/...` depuis le workspace Actions → blob vide).
    if [ -f "$repo/$p" ]; then
      blob=$(git -C "$repo" hash-object "$p" 2>/dev/null || true)
      [ -n "$blob" ] && printf '%s\t%s\n' "$p" "$blob" >> "$out"
    elif blob=$(git -C "$repo" rev-parse --verify "HEAD:$p" 2>/dev/null); then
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
