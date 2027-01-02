#!/usr/bin/env bash
# Contrôles mécaniques d'une feature, sans modèle, avant opencode.
#
#   opencode/verify-mech-checks.sh --repo <dir> --isa <isa.md> [--feature F2]
#       [--base main] --out <rapport.md> [--json <rapport.json>]
#       [--raw-test-timeout-min N]
#       [--work-dir <dir>] [--allow-fail] [--no-copy] [--extra-repo <dir>]...
#       [--merged-commits <liste>] | --list-unanchored
#
# Lance, sur une copie du dépôt (jamais dans la cible) :
#   - les tests (Flutter 3.44.8 ou PHPUnit/php -l selon le dépôt) ;
#   - l'analyse statique ;
#   - les goldens existants (relancés, jamais régénérés) ;
#   - l'existence et l'ancrage des preuves au SHA ;
#   - le scan de secrets (gitleaks).
# --extra-repo (répétable) : dépôt annexe (extra_repos du run) où chercher une
# preuve introuvable dans la cible (fichier absent, SHA absent ou non ancré).
# --merged-commits : commits de PR fusionnées du même dépôt (merged-pr-commits.sh),
# seuls commits acceptés hors de l'historique. Absente ou vide : aucun.
# --list-unanchored : affiche les commits cités hors de l'historique, puis s'arrête.
# Le rapport est injecté dans le prompt comme fait établi. Code 1 si un
# contrôle critique échoue (sauf --allow-fail), pour ne pas dépenser de quota.
# --raw-test-timeout-min N : plafond par commande lancée (tests compris), en
# minutes, défaut 45 (RAW_TEST_TIMEOUT_MINUTES sinon), borné au timeout du job
# (110 min). Un contrôle coupé par ce plafond (code 124) est un FAIL explicite
# « test coupé au plafond de N min », jamais un PASS.
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,27p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

repo="" isa="" feature="" base=main out="" json_out="" work="" allow_fail=0 copy=1 merged_commits="" list_unanchored=0
raw_test_timeout_min=${RAW_TEST_TIMEOUT_MINUTES:-45}
declare -a extra_repos=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --repo) repo=${2-}; shift 2 ;;
    --isa) isa=${2-}; shift 2 ;;
    --feature) feature=${2-}; shift 2 ;;
    --base) base=${2-}; shift 2 ;;
    --out) out=${2-}; shift 2 ;;
    --json) json_out=${2-}; shift 2 ;;
    --work-dir) work=${2-}; shift 2 ;;
    --allow-fail) allow_fail=1; shift ;;
    --no-copy) copy=0; shift ;;
    --merged-commits) merged_commits=${2-}; shift 2 ;;
    --raw-test-timeout-min|--timeout-min) raw_test_timeout_min=${2-}; shift 2 ;;
    --list-unanchored) list_unanchored=1; shift ;;
    --extra-repo) extra_repos+=("${2-}"); shift 2 ;;
    -h|--help) usage ;;
    *) die "option inconnue : $1" ;;
  esac
done
[ -n "$repo" ] && [ -d "$repo" ] || die "--repo requis"
[ -n "$isa" ] && [ -f "$isa" ] || die "--isa requis"
[ -n "$out" ] || [ "$list_unanchored" -eq 1 ] || die "--out requis"
# Plafond par commande : positif, borné au timeout du job (110 min dans _agent-run).
[[ "$raw_test_timeout_min" =~ ^[1-9][0-9]*$ ]] && [ "$raw_test_timeout_min" -le 110 ] \
  || die "--raw-test-timeout-min invalide (entier 1 à 110, timeout du job) : $raw_test_timeout_min"

# cited_shas : commits cités dans le texte lu sur stdin, backtickés (7–40 hex) ou précédés de SHA/commit.
cited_shas() {
  # shellcheck disable=SC2016 # regex en quotes simples : aucun backtick à évaluer
  grep -oE '`[0-9a-f]{7,40}`|(SHA|sha|commit|Commit)[ :]+[0-9a-f]{7,40}' 2>/dev/null \
    | grep -oE '[0-9a-f]{7,40}`?$' | tr -d '`' || true
}

# in_history <sha> : le commit existe et est un ancêtre de HEAD.
in_history() {
  git -C "$repo" cat-file -e "$1^{commit}" 2>/dev/null \
    && git -C "$repo" merge-base --is-ancestor "$1" HEAD 2>/dev/null
}

if [ "$list_unanchored" -eq 1 ]; then
  while IFS= read -r sha; do
    [ -z "$sha" ] || in_history "$sha" || printf '%s\n' "$sha"
  done < <(cited_shas < "$isa" | sort -u)
  exit 0
fi

script_dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
# shellcheck disable=SC2329 # appelée par trap
cleanup() {
  rm -rf "$tmp"
  if [ -n "${owned_work:-}" ] && [ -d "${owned_work:-}" ]; then rm -rf "$owned_work"; fi
}
trap cleanup EXIT

critical=0
declare -a lines=()
add() { lines+=("$1"); }

# ── Copie de travail (lecture seule sur la cible) ────────────────────────────
if [ "$copy" -eq 1 ]; then
  if [ -z "$work" ]; then
    work=$(mktemp -d "$tmp/work.XXXXXX")
    owned_work=$work
  fi
  cp -a "$repo/." "$work/" 2>/dev/null || true
  rm -rf "$work/.git"
else
  work=$repo
fi

kind=unknown
if [ -f "$work/pubspec.yaml" ]; then
  kind=flutter
elif [ -f "$work/composer.json" ] || [ -f "$work/artisan" ]; then
  kind=php
fi

run_check() {
  # run_check <nom> <répertoire> <commande...> : exécute, écrit la sortie, retourne le code.
  local name=$1 dir=$2
  shift 2
  local log="$tmp/${name}.log" start end rc=0
  start=$(date +%s)
  ( cd "$dir" && timeout "$((raw_test_timeout_min * 60))" "$@" ) >"$log" 2>&1 || rc=$?
  end=$(date +%s)
  printf '%s|%s|%s|%s\n' "$name" "$rc" "$((end - start))" "$log"
  return 0
}

# Libellé d'un test coupé par le plafond (code 124 de timeout) : BLOCK explicite.
cut_detail() { # $1=libellé $2=secondes
  printf '%s : test coupé au plafond de %s min (code 124, %ss)' "$1" "$raw_test_timeout_min" "$2"
}

# ── Dépôts annexes : recherche d'une preuve absente de la cible ─────────────
# Seuls les dépôts git existants sont retenus ; lecture seule (git -C ... lecture).
declare -a extras=()
for e in "${extra_repos[@]}"; do
  [ -n "$e" ] && git -C "$e" rev-parse --git-dir >/dev/null 2>&1 && extras+=("$e")
done

# extra_find_path <chemin|nom> : affiche "<dépôt>:<chemin>" de la première correspondance
extra_find_path() {
  local p=$1 e m
  for e in "${extras[@]}"; do
    case "$p" in
      */*)
        if git -C "$e" cat-file -e "HEAD:$p" 2>/dev/null; then
          printf '%s:%s\n' "$(basename "$e")" "$p"; return 0
        fi ;;
      *)
        m=$(git -C "$e" ls-tree -r --name-only HEAD 2>/dev/null \
          | awk -F/ -v f="$p" '{if ($NF==f) {print; exit}}')
        if [ -n "$m" ]; then printf '%s:%s\n' "$(basename "$e")" "$m"; return 0; fi ;;
    esac
  done
  return 1
}

# extra_anchor_sha <sha> : affiche le dépôt où le commit existe et est ancré (ancêtre de HEAD
# ou contenu dans une branche distante origin/*)
extra_anchor_sha() {
  local sha=$1 e
  for e in "${extras[@]}"; do
    git -C "$e" cat-file -e "$sha^{commit}" 2>/dev/null || continue
    if git -C "$e" merge-base --is-ancestor "$sha" HEAD 2>/dev/null \
       || [ -n "$(git -C "$e" branch -r --contains "$sha" 2>/dev/null | head -n 1)" ]; then
      basename "$e"; return 0
    fi
  done
  return 1
}

# ── Branches distantes du dépôt cible (preuves hors HEAD) ──────────────────
# Fetch borné des refs refs/heads/* (si un remote existe), sans identifiants
# affichés ; aucune modification de la branche de travail ni de HEAD.
# Garde-fous : main/master et branches de verdict (verify/*, max/*, build/*)
# ne sont jamais utilisées comme preuve.
remote_fetch_tried=0
remote_fetch_ok=0
remote_search_init=0
remote_refs_cache=""
remote_refs_loaded=0

fetch_remote_refs() {
  local remote
  remote=$(git -C "$repo" remote 2>/dev/null | sed -n '1p') || return 1
  [ -n "$remote" ] || return 1
  if [ "$remote_fetch_tried" -eq 1 ]; then
    [ "$remote_fetch_ok" -eq 1 ]
    return
  fi
  remote_fetch_tried=1
  if timeout "${MECH_FETCH_TIMEOUT:-30}" env GIT_TERMINAL_PROMPT=0 \
      git -C "$repo" fetch --quiet --no-tags "$remote" \
      "+refs/heads/*:refs/remotes/$remote/*" \
      >/dev/null 2>&1; then
    remote_fetch_ok=1
    return 0
  fi
  remote_fetch_ok=0
  return 1
}

# remote_search_ready : tente le fetch borné une seule fois, silencieusement.
remote_search_ready() {
  if [ "$remote_search_init" -eq 0 ]; then
    remote_search_init=1
    fetch_remote_refs || true
  fi
  return 0
}

# remote_branch_ok <nom> : une branche distante éligible (hors main/master
# et les branches de verdict produites par le pipeline).
remote_branch_ok() {
  case "$1" in
    main|master|verify/*|max/*|build/*) return 1 ;;
  esac
  return 0
}

# remote_branch_display <ref> : nom court de la branche distante.
remote_branch_display() {
  local ref=$1
  local b=${ref#refs/remotes/*/}
  printf '%s\n' "$b"
}

# remote_refs_eligible : refnames des branches distantes éligibles.
remote_refs_eligible() {
  if [ "$remote_refs_loaded" -eq 0 ]; then
    remote_search_ready
    remote_refs_cache=$(git -C "$repo" for-each-ref --format='%(refname)' refs/remotes/ 2>/dev/null \
      | while IFS= read -r ref; do
          b=${ref#refs/remotes/*/}
          remote_branch_ok "$b" || continue
          printf '%s\n' "$ref"
        done)
    remote_refs_loaded=1
  fi
  if [ -n "$remote_refs_cache" ]; then
    printf '%s\n' "$remote_refs_cache"
  fi
  return 0
}

# remote_find_path <chemin|nom> : cherche dans l'arbre des branches distantes
# éligibles. Renseigne remote_path_branch / remote_path si la correspondance
# est unique (même règle d'ambiguïté que pour HEAD) ; retourne 1 sinon.
remote_find_path() {
  local p=$1 ref q u
  remote_path_branch=""
  remote_path=""
  remote_path_list=""
  local -a paths=()
  if [[ "$p" == */* ]]; then
    # Chemin cité avec dossier : correspondance exacte ou suffixe de dossier
    # (.../kaggle-isc78/seq/report.json, jamais xkaggle-isc78/...).
    for ref in $(remote_refs_eligible); do
      while IFS= read -r q; do
        case "$q" in
          "$p"|*/"$p") paths+=("$q") ;;
        esac
      done < <(git -C "$repo" ls-tree -r --name-only "$ref" 2>/dev/null)
    done
  else
    for ref in $(remote_refs_eligible); do
      while IFS= read -r q; do
        if [ "$(basename "$q")" = "$p" ]; then
          paths+=("$q")
        fi
      done < <(git -C "$repo" ls-tree -r --name-only "$ref" 2>/dev/null)
    done
  fi
  # une seule correspondance distincte, sinon ambiguïté (FAIL comme pour HEAD)
  local n
  n=$(printf '%s\n' "${paths[@]}" | sort -u | awk 'NF' | wc -l)
  if [ "$n" -eq 0 ]; then
    return 1
  fi
  if [ "$n" -gt 1 ]; then
    remote_path_list=$(printf '%s\n' "${paths[@]}" | sort -u)
    return 1
  fi
  u=$(printf '%s\n' "${paths[@]}" | sort -u | sed -n '1p')
  for ref in $(remote_refs_eligible); do
    if git -C "$repo" cat-file -e "$ref:$u" 2>/dev/null; then
      remote_path="$u"
      remote_path_branch=$(remote_branch_display "$ref")
      return 0
    fi
  done
  return 1
}

# remote_sha_branch <sha> : affiche le nom d'une branche distante éligible
# contenant <sha> (git branch -r --contains), ou rien.
remote_sha_branch() {
  local sha=$1 line ref b
  remote_search_ready
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    case "$line" in *'->'*) continue ;; esac
    ref=$(printf '%s\n' "$line" | awk '{print $1}')
    b=${ref#*/}
    remote_branch_ok "$b" || continue
    printf '%s\n' "$b"
    return 0
  done < <(git -C "$repo" branch -r --contains "$sha" 2>/dev/null)
  return 1
}

# ── Fichiers de la feature (ou du diff) ──────────────────────────────────────
files=""
if [ -n "$feature" ]; then
  files=$("$script_dir/isa-features.sh" files "$isa" --feature "$feature" 2>/dev/null || true)
else
  files=$(git -C "$repo" diff --name-only "$base...HEAD" 2>/dev/null || true)
fi

# ── Tests ────────────────────────────────────────────────────────────────────
tests_status=SKIP tests_detail=""
case "$kind" in
  flutter)
    flutter_bin=${FLUTTER_BIN:-flutter}
    if ! command -v "$flutter_bin" >/dev/null 2>&1; then
      tests_status=FAIL
      tests_detail="flutter introuvable (3.44.8 attendu)"
      critical=1
    else
      pub=$(run_check flutter-pub "$work" "$flutter_bin" pub get)
      IFS='|' read -r _ prc _ _ <<< "$pub"
      if [ "$prc" -ne 0 ]; then
        tests_status=FAIL
        if [ "$prc" -eq 124 ]; then
          tests_detail="flutter pub get coupé au plafond de ${raw_test_timeout_min} min (code 124, voir journal)"
        else
          tests_detail="flutter pub get a échoué (voir journal)"
        fi
        critical=1
      else
        res=$(run_check flutter-test "$work" "$flutter_bin" test)
        IFS='|' read -r _ trc tsec _ <<< "$res"
        if [ "$trc" -eq 0 ]; then
          tests_status=PASS
          tests_detail="flutter test (${tsec}s)"
        elif [ "$trc" -eq 124 ]; then
          tests_status=FAIL
          tests_detail=$(cut_detail "flutter test" "$tsec")
          critical=1
        else
          tests_status=FAIL
          tests_detail="flutter test code $trc (${tsec}s)"
          critical=1
        fi
      fi
    fi
    ;;
  php)
    if [ -f "$work/artisan" ] && [ -f "$work/vendor/autoload.php" ]; then
      res=$(run_check phpunit "$work" php artisan test)
    elif [ -f "$work/vendor/bin/phpunit" ]; then
      res=$(run_check phpunit "$work" php vendor/bin/phpunit)
    else
      # Pas de dépendances installées : au minimum la syntaxe des fichiers PHP.
      : > "$tmp/php-lint.log"
      lrc=0
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        case "$f" in *.php) ;; *) continue ;; esac
        [ -f "$work/$f" ] || continue
        ( cd "$work" && php -l "$f" ) >> "$tmp/php-lint.log" 2>&1 || lrc=$?
      done <<< "$files"
      res="php-lint|$lrc|0|$tmp/php-lint.log"
    fi
    IFS='|' read -r _ trc tsec _ <<< "$res"
    if [ "$trc" -eq 0 ]; then
      tests_status=PASS
      tests_detail="tests PHP (${tsec}s)"
    elif [ "$trc" -eq 124 ]; then
      tests_status=FAIL
      tests_detail=$(cut_detail "tests PHP" "$tsec")
      critical=1
    else
      tests_status=FAIL
      tests_detail="tests PHP code $trc (${tsec}s)"
      critical=1
    fi
    ;;
  *)
    tests_status=SKIP
    tests_detail="type de dépôt non reconnu (ni pubspec.yaml ni composer.json)"
    ;;
esac
add "- Tests : **$tests_status**${tests_detail:+ — $tests_detail}"

# ── Analyse statique ─────────────────────────────────────────────────────────
static_status=SKIP static_detail=""
case "$kind" in
  flutter)
    if command -v "${FLUTTER_BIN:-flutter}" >/dev/null 2>&1; then
      res=$(run_check flutter-analyze "$work" "${FLUTTER_BIN:-flutter}" analyze --no-pub --no-fatal-infos --no-fatal-warnings)
      IFS='|' read -r _ arc asec alog <<< "$res"
      # info/warning listés mais non bloquants (seules les erreurs le sont, cf. --no-fatal-*)
      static_noise=$(grep -cE '^\s*(info|warning) •' "$alog" 2>/dev/null || true)
      static_noise=${static_noise:-0}
      if [ "$arc" -eq 0 ]; then
        static_status=PASS; static_detail="flutter analyze --no-pub (${asec}s)"
        [ "$static_noise" -gt 0 ] && static_detail="$static_detail, $static_noise info/warning non bloquant(s)"
      elif [ "$arc" -eq 124 ]; then
        static_status=FAIL; static_detail="flutter analyze coupé au plafond de ${raw_test_timeout_min} min (code 124, ${asec}s)"; critical=1
      else
        static_status=FAIL; static_detail="flutter analyze code $arc (${asec}s)"; critical=1
      fi
    else
      static_status=FAIL; static_detail="flutter introuvable"; critical=1
    fi
    ;;
  php)
    : > "$tmp/php-analyze.log"
    arc=0
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      case "$f" in *.php) ;; *) continue ;; esac
      [ -f "$work/$f" ] || continue
      ( cd "$work" && php -l "$f" ) >> "$tmp/php-analyze.log" 2>&1 || arc=$?
    done <<< "$files"
    if [ "$arc" -eq 0 ]; then
      static_status=PASS; static_detail="php -l sur les fichiers de la feature"
    else
      static_status=FAIL; static_detail="php -l code $arc"; critical=1
    fi
    ;;
  *) static_status=SKIP; static_detail="non applicable" ;;
esac
add "- Analyse statique : **$static_status**${static_detail:+ — $static_detail}"
if [ "$kind" = flutter ] && [ -n "${alog:-}" ] && [ -s "$alog" ]; then
  while IFS= read -r iw; do
    [ -n "$iw" ] || continue
    add "  - $iw"
  done < <(grep -E '^\s*(info|warning) •' "$alog" 2>/dev/null || true)
fi

# ── Goldens existants (jamais régénérés) ─────────────────────────────────────
goldens_status=SKIP goldens_detail=""
if [ "$kind" = flutter ]; then
  if [ -d "$work/test/goldens" ]; then
    res=$(run_check flutter-goldens "$work" "${FLUTTER_BIN:-flutter}" test test/goldens)
    IFS='|' read -r _ grc gsec _ <<< "$res"
    if [ "$grc" -eq 0 ]; then
      goldens_status=PASS; goldens_detail="goldens relancés sans --update-goldens (${gsec}s)"
    elif [ "$grc" -eq 124 ]; then
      goldens_status=FAIL; goldens_detail=$(cut_detail "goldens" "$gsec"); critical=1
    else
      goldens_status=FAIL; goldens_detail="goldens code $grc (${gsec}s)"; critical=1
    fi
  else
    goldens_status=SKIP; goldens_detail="aucun dossier test/goldens"
  fi
else
  goldens_status=SKIP; goldens_detail="non applicable"
fi
add "- Goldens : **$goldens_status**${goldens_detail:+ — $goldens_detail}"

# uv_dir_path <chemin> : une commande « uv run --directory <d> … <chemin> » lit ce chemin depuis <d>.
# Affiche <d>/<chemin> seulement si la feature cite ce couple exact et si le fichier est versionné.
uv_dir_path() {
  local p=$1 cmd d i
  local -a t=()
  while IFS= read -r cmd; do
    read -r -a t <<< "$cmd" || true
    d=""
    for ((i = 2; i < ${#t[@]}; i++)); do
      case "${t[i]}" in
        --directory|-C) d=${t[i+1]:-}; i=$((i + 1)) ;;
        --directory=*) d=${t[i]#*=} ;;
        "$p"|"$p"::*)
          [[ "$d" =~ ^[A-Za-z0-9._][A-Za-z0-9._/-]*$ ]] || continue
          case "/$d/$p/" in */../*) continue ;; esac
          if git -C "$repo" cat-file -e "HEAD:${d%/}/$p" 2>/dev/null; then
            printf '%s/%s\n' "${d%/}" "$p"; return 0
          fi ;;
      esac
    done
  done < <(printf '%s\n' "$ev_text" | grep -oE 'uv run [^]·|`]*' || true)
  return 1
}

# cd_dir_path <chemin> : une commande « cd <d> && … <chemin> » lit ce chemin depuis <d>, jusqu'au
# « cd » suivant ou à la fin de la preuve. Affiche <d>/<chemin> si ce fichier est versionné.
cd_dir_path() {
  local p=$1 seg d w
  local -a t=()
  while IFS= read -r seg; do
    seg=${seg#cd }
    d=${seg%%[ ;&]*}
    [[ "$d" =~ ^[A-Za-z0-9._][A-Za-z0-9._/-]*$ ]] || continue
    case "/$d/$p/" in */../*) continue ;; esac
    read -r -a t <<< "$seg" || true
    for w in "${t[@]}"; do
      w=${w#[\"\'(]}; w=${w%%::*}; w=${w%[],;:.\"\')]}
      [ "$w" = "$p" ] || [ "$w" = "./$p" ] || continue
      if git -C "$repo" cat-file -e "HEAD:${d%/}/$p" 2>/dev/null; then
        printf '%s/%s\n' "${d%/}" "$p"; return 0
      fi
      break
    done
  done < <(printf '%s\n' "$ev_text" \
    | sed -E 's/(^|[^A-Za-z0-9_.\/-])cd +/\1\ncd /g' \
    | sed -E 's/[]`].*$//' \
    | grep -E '^cd [^ ;&]+ *(&&|;)' || true)
  return 1
}

# outside_repo <chemin> : le texte ne cite ce chemin que sous la racine /tmp/, jamais en relatif.
# Un tel fichier n'a jamais été dans le dépôt : signalé, à juger par le relecteur, sans bloquer.
outside_repo() {
  local p=$1 re
  case "$p" in tmp/*) ;; *) return 1 ;; esac
  case "/$p/" in */../*) return 1 ;; esac
  re=$(printf '%s' "$p" | sed 's/[.]/[.]/g')
  # Pas de tube vers grep -q : sur une grande ISA, il couperait printf et fausserait le code.
  grep -qE "(^|[^A-Za-z0-9_.@/}~-])/$re([^A-Za-z0-9_]|\$)" <<< "$ev_text" || return 1
  ! grep -qE "(^|[^A-Za-z0-9_.@/-])$re([^A-Za-z0-9_]|\$)" <<< "$ev_text"
}

# merged_pr_of <sha> : numéro de la PR fusionnée du même dépôt qui contient ce commit.
merged_pr_of() {
  [ -n "$merged_commits" ] && [ -f "$merged_commits" ] || return 1
  awk -v s="$1" 'length($1)==40 && index($1,s)==1 && $2 ~ /^[0-9]+$/ {print $2; f=1; exit} END {exit !f}' "$merged_commits"
}

# ── Preuves : existence + ancrage au SHA ─────────────────────────────────────
ev_status=PASS ev_missing=0 ev_unanchored=0 ev_total=0 ev_outside=0
if [ -n "$feature" ]; then
  ev_paths=$("$script_dir/isa-features.sh" evidence "$isa" --feature "$feature" 2>/dev/null || true)
  ev_text=$("$script_dir/isa-features.sh" extract "$isa" --feature "$feature" 2>/dev/null || true)
else
  # shellcheck disable=SC2016 # regex en quotes simples : aucun backtick à évaluer
  ev_paths=$(grep -iE 'preuve|evidence' "$isa" 2>/dev/null | grep -oE '([A-Za-z0-9_.@-]+/)+[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|toml|json|xml|plist|gradle|properties|sh|rs|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)([^A-Za-z0-9_]|$)|[A-Za-z0-9_.@-]+\.(dart|php|md|ya?ml|toml|json|xml|plist|gradle|properties|sh|rs|ts|tsx|js|jsx|kt|swift|java|py|png|jpe?g|golden)([^A-Za-z0-9_]|$)' 2>/dev/null | sed -E 's/[^A-Za-z0-9_]$//' | sort -u || true)
  ev_text=$(cat "$isa")
fi
declare -a ev_notes=()
ev_hit=""
# Index des fichiers versionnés (HEAD), pour la résolution des noms sans chemin.
ev_all_files=$(git -C "$repo" ls-tree -r --name-only HEAD 2>/dev/null || true)
while IFS= read -r p; do
  [ -n "$p" ] || continue
  ev_total=$((ev_total + 1))
  case "$p" in
    */*)
      # Chemin complet fourni : vérification exacte, inchangée.
      if ! git -C "$repo" cat-file -e "HEAD:$p" 2>/dev/null; then
        if ev_hit=$(uv_dir_path "$p"); then
          ev_notes+=("résolu (uv --directory) : $p -> $ev_hit")
        elif ev_hit=$(cd_dir_path "$p"); then
          ev_notes+=("résolu (cd) : $p -> $ev_hit")
        elif ev_hit=$(extra_find_path "$p"); then
          ev_notes+=("résolu dans dépôt annexe : $p -> $ev_hit")
        elif remote_find_path "$p"; then
          ev_notes+=("résolu sur la branche $remote_path_branch : $p -> $remote_path")
        elif [ -n "$remote_path_list" ]; then
          ev_missing=$((ev_missing + 1))
          critical=1
          ev_notes+=("ambigu : $p -> $(printf '%s' "$remote_path_list" | tr '\n' ',' | sed -E 's/,$//;s/,/, /g')")
        elif outside_repo "$p"; then
          ev_outside=$((ev_outside + 1))
          ev_notes+=("hors dépôt, à juger : /$p")
        else
          ev_missing=$((ev_missing + 1))
          critical=1
          ev_notes+=("absent : $p")
        fi
      fi
      ;;
    *)
      # Nom de fichier sans chemin : d'abord le dossier de l'ISA, puis tout l'arbre HEAD.
      ev_local=""
      ev_isa_dir=$(cd "$(dirname "$isa")" 2>/dev/null && pwd -P) || ev_isa_dir=""
      ev_repo_dir=$(cd "$repo" 2>/dev/null && pwd -P) || ev_repo_dir=""
      if [ -n "$ev_isa_dir" ] && [ -n "$ev_repo_dir" ]; then
        case "$ev_isa_dir/" in
          "$ev_repo_dir"/*)
            ev_isa_rel=${ev_isa_dir#"$ev_repo_dir"}
            ev_isa_rel=${ev_isa_rel#/}
            if [ -n "$ev_isa_rel" ]; then
              ev_candidate="$ev_isa_rel/$p"
            else
              ev_candidate="$p"
            fi
            if git -C "$repo" cat-file -e "HEAD:$ev_candidate" 2>/dev/null; then
              ev_local=$ev_candidate
            fi
            ;;
        esac
      fi
      if [ -n "$ev_local" ]; then
        ev_notes+=("résolu (dossier ISA) : $p -> $ev_local")
        continue
      fi
      ev_matches=$(printf '%s\n' "$ev_all_files" | awk -F/ -v f="$p" '{n=split($0,a,"/"); if (a[n]==f) print}')
      ev_nmatch=0
      [ -n "$ev_matches" ] && ev_nmatch=$(printf '%s\n' "$ev_matches" | grep -c .)
      if [ "$ev_nmatch" -eq 1 ]; then
        ev_notes+=("résolu : $p -> $ev_matches")
      elif [ "$ev_nmatch" -eq 0 ]; then
        if ev_hit=$(extra_find_path "$p"); then
          ev_notes+=("résolu dans dépôt annexe : $p -> $ev_hit")
        elif remote_find_path "$p"; then
          ev_notes+=("résolu sur la branche $remote_path_branch : $p -> $remote_path")
        elif [ -n "$remote_path_list" ]; then
          ev_missing=$((ev_missing + 1))
          critical=1
          ev_notes+=("ambigu : $p -> $(printf '%s' "$remote_path_list" | tr '\n' ',' | sed -E 's/,$//;s/,/, /g')")
        else
          ev_missing=$((ev_missing + 1))
          critical=1
          ev_notes+=("absent : $p (aucune correspondance dans l'arbre)")
        fi
      else
        ev_missing=$((ev_missing + 1))
        critical=1
        ev_notes+=("ambigu : $p -> $(printf '%s' "$ev_matches" | tr '\n' ',' | sed -E 's/,$//;s/,/, /g')")
      fi
      ;;
  esac
done <<< "$ev_paths"

# SHA cités : dans l'historique, ou dans une PR fusionnée du même dépôt (squash), ou dans un dépôt annexe.
while IFS= read -r sha; do
  [ -n "$sha" ] || continue
  if in_history "$sha"; then
    :
  elif ev_hit=$(merged_pr_of "$sha"); then
    ev_notes+=("SHA $sha dans la PR fusionnée #$ev_hit")
  elif ev_hit=$(remote_sha_branch "$sha"); then
    ev_notes+=("SHA $sha ancré sur la branche $ev_hit")
  elif ev_hit=$(extra_anchor_sha "$sha"); then
    ev_notes+=("SHA $sha ancré dans le dépôt annexe $ev_hit")
  else
    ev_unanchored=$((ev_unanchored + 1))
    critical=1
    ev_notes+=("SHA non ancré : $sha")
  fi
done < <(printf '%s\n' "$ev_text" | cited_shas)

if [ "$ev_missing" -gt 0 ] || [ "$ev_unanchored" -gt 0 ]; then
  ev_status=FAIL
  critical=1
fi
add "- Preuves : **$ev_status** — $ev_total fichier(s), $ev_missing absent(s), $ev_unanchored SHA non ancré(s), $ev_outside hors dépôt"
if [ "${#ev_notes[@]}" -gt 0 ]; then
  for ev_note in "${ev_notes[@]}"; do
    add "  - $ev_note"
  done
fi

# ── Secrets ──────────────────────────────────────────────────────────────────
secrets_status=SKIP secrets_detail=""
gitleaks_bin=${GITLEAKS_BIN:-}
if [ -z "$gitleaks_bin" ]; then
  gitleaks_bin=$(command -v gitleaks 2>/dev/null || true)
fi
if [ -n "$gitleaks_bin" ]; then
  if git -C "$repo" rev-parse --verify --quiet "$base^{commit}" >/dev/null 2>&1 \
     && [ "$(git -C "$repo" rev-list --count "$base..HEAD" 2>/dev/null || echo 0)" -gt 0 ]; then
    if "$gitleaks_bin" detect --source "$repo" --log-opts="$base..HEAD" --no-banner --redact >"$tmp/gitleaks.log" 2>&1; then
      secrets_status=PASS; secrets_detail="gitleaks sur $base..HEAD"
    else
      secrets_status=FAIL; secrets_detail="gitleaks a détecté un secret"; critical=1
    fi
  else
    if "$gitleaks_bin" detect --source "$repo" --no-git --no-banner --redact >"$tmp/gitleaks.log" 2>&1; then
      secrets_status=PASS; secrets_detail="gitleaks sans historique"
    else
      secrets_status=FAIL; secrets_detail="gitleaks a détecté un secret"; critical=1
    fi
  fi
else
  secrets_status=SKIP; secrets_detail="gitleaks absent"
fi
add "- Secrets : **$secrets_status**${secrets_detail:+ — $secrets_detail}"

# ── Rapport ──────────────────────────────────────────────────────────────────
mkdir -p "$(dirname "$out")"
{
  printf '# Contrôles mécaniques — %s\n\n' "${feature:-ISA entière}"
  printf 'Dépôt : %s\n' "$kind"
  printf 'Plafond par commande de test : %s min\n\n' "$raw_test_timeout_min"
  for l in "${lines[@]}"; do printf '%s\n' "$l"; done
  # shellcheck disable=SC2016 # backticks affichés, pas exécutés
  printf '\nAucun golden n'\''a été régénéré (`--update-goldens` interdit).\n'
} > "$out"

if [ -n "$json_out" ]; then
  mkdir -p "$(dirname "$json_out")"
  jq -n \
    --arg repo "$kind" --arg feature "$feature" \
    --arg tests "$tests_status" --arg tests_detail "$tests_detail" \
    --arg static "$static_status" --arg static_detail "$static_detail" \
    --arg goldens "$goldens_status" --arg goldens_detail "$goldens_detail" \
    --arg evidence "$ev_status" --argjson evidence_total "$ev_total" \
    --argjson evidence_missing "$ev_missing" --argjson evidence_unanchored "$ev_unanchored" \
    --argjson evidence_outside "$ev_outside" \
    --arg secrets "$secrets_status" --arg secrets_detail "$secrets_detail" \
    '{project:$repo,feature:$feature,
      tests:{status:$tests,detail:$tests_detail},
      static:{status:$static,detail:$static_detail},
      goldens:{status:$goldens,detail:$goldens_detail},
      evidence:{status:$evidence,total:$evidence_total,missing:$evidence_missing,unanchored:$evidence_unanchored,outside:$evidence_outside},
      secrets:{status:$secrets,detail:$secrets_detail}}' > "$json_out"
fi

cat "$out"
if [ "$critical" -ne 0 ] && [ "$allow_fail" -eq 0 ]; then
  exit 1
fi
exit 0
