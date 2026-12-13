#!/usr/bin/env bash
# Routeur assembleur ISA (lots P1–P4) — bash pur, 0 LLM, 0 quota.
#
#   opencode/isa-pipeline-router.sh decide \
#     --isa I --state S [--branch B] [--repo-dir D] [--cache-dir C] \
#     [--max-parallel N] [--max-retries N] [--head-sha SHA] [--json]
#
# Lit l'ISA, l'état machine (JSON) et optionnellement le cache verify/max.
# Sortie (stdout) : une seule prochaine action JSON parmi :
#   vera | serena | build-parallel | verify-parallel | max-parallel |
#   max-global | pause-human | close-prep | done |
#   stop-quota | stop-retry-cap | stop-timeout | stop-oom
#
# Décisions Papa figées :
#   - max_parallel défaut = 2
#   - plafond essais BLOCK / feature = 2 → stop-retry-cap
#   - close-prep = étape déterministe (pas de LLM ici)
#   - close_prep DONE → done (no-op, pas de re-dispatch)
#   - quota/limit → stop-quota ; 124/timeout → stop-timeout ; 137/oom → stop-oom
#     (aucun de ces stops ne relance automatiquement)
#
# Aucune écriture dépôt ; aucun appel opencode ; aucun secret.
# shellcheck disable=SC2015
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
DEFAULT_MAX_PARALLEL=2
DEFAULT_MAX_RETRIES=2

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//' >&2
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

require_jq() {
  command -v jq >/dev/null 2>&1 || die "jq requis"
}

# Normalise un statut machine.
norm_status() {
  local s=${1-}
  s=${s^^}
  case "$s" in
    PASS|OK) printf 'PASS' ;;
    BLOCK|FAIL) printf 'BLOCK' ;;
    PENDING|""|NULL) printf 'PENDING' ;;
    TIMEOUT) printf 'TIMEOUT' ;;
    QUOTA|LIMIT) printf 'QUOTA' ;;
    OOM) printf 'OOM' ;;
    DONE) printf 'DONE' ;;
    *) printf 'PENDING' ;;
  esac
}

feature_list() {
  local isa=$1
  "$HERE/isa-features.sh" list "$isa" --json | jq -r '.features[].id'
}

# Empreinte ISC (cases) d'une feature — pour invalider build/verify/max périmés.
feature_isc_hash() {
  local isa=$1 feature=$2 repo=$3
  if [ -n "$repo" ] && [ -d "$repo" ]; then
    "$HERE/isa-features.sh" hash "$isa" --feature "$feature" --repo "$repo" 2>/dev/null || printf ''
  else
    # Sans repo : hash des états ISC seuls (déterministe, lecture ISA).
    "$HERE/isa-features.sh" extract "$isa" --feature "$feature" 2>/dev/null \
      | sha256sum | awk '{print $1}'
  fi
}

state_get() {
  # state_get FILE JQ_EXPR DEFAULT
  local file=$1 expr=$2 default=${3-}
  local v
  v=$(jq -r "$expr // empty" "$file" 2>/dev/null || true)
  if [ -z "$v" ] || [ "$v" = null ]; then
    printf '%s' "$default"
  else
    printf '%s' "$v"
  fi
}

cell_status() {
  # cell_status STATE FEATURE KEY  → PASS|BLOCK|PENDING|…
  local state=$1 feature=$2 key=$3
  norm_status "$(state_get "$state" ".features[\"$feature\"].$key" PENDING)"
}

cell_retries() {
  local state=$1 feature=$2
  state_get "$state" ".features[\"$feature\"].retries" 0
}

cell_hash() {
  local state=$1 feature=$2
  state_get "$state" ".features[\"$feature\"].isc_hash" ""
}

# Verdict verify 3/3 depuis cache (si fourni), sinon état.
verify_feature_status() {
  local state=$1 cache=$2 isa=$3 feature=$4 repo=$5
  if [ -n "$cache" ] && [ -d "$cache" ] && [ -n "$repo" ] && [ -d "$repo" ]; then
    local v
    v=$("$HERE/verify-parallel-plan.sh" feature-verdict \
      --cache-dir "$cache" --isa "$isa" --feature "$feature" --repo "$repo" 2>/dev/null || true)
    case "$v" in
      PASS|BLOCK) printf '%s' "$v"; return 0 ;;
    esac
  fi
  # Agrège CR / silas / forge depuis l'état.
  local cr silas forge
  cr=$(cell_status "$state" "$feature" code_review)
  silas=$(cell_status "$state" "$feature" silas)
  forge=$(cell_status "$state" "$feature" forge)
  if [ "$cr" = PASS ] && [ "$silas" = PASS ] && [ "$forge" = PASS ]; then
    printf 'PASS'
  elif [ "$cr" = BLOCK ] || [ "$silas" = BLOCK ] || [ "$forge" = BLOCK ]; then
    printf 'BLOCK'
  elif [ "$cr" = QUOTA ] || [ "$silas" = QUOTA ] || [ "$forge" = QUOTA ]; then
    printf 'QUOTA'
  elif [ "$cr" = TIMEOUT ] || [ "$silas" = TIMEOUT ] || [ "$forge" = TIMEOUT ] \
    || [ "$cr" = OOM ] || [ "$silas" = OOM ] || [ "$forge" = OOM ]; then
    printf 'TIMEOUT'
  else
    printf 'PENDING'
  fi
}

max_feature_status() {
  local state=$1 cache=$2 isa=$3 feature=$4 repo=$5
  if [ -n "$cache" ] && [ -d "$cache" ] && [ -n "$repo" ] && [ -d "$repo" ]; then
    local v
    v=$("$HERE/max-parallel-plan.sh" feature-verdict \
      --cache-dir "$cache" --isa "$isa" --feature "$feature" --repo "$repo" 2>/dev/null || true)
    case "$v" in
      PASS|BLOCK) printf '%s' "$v"; return 0 ;;
    esac
  fi
  cell_status "$state" "$feature" max
}

emit_decision() {
  local next=$1 reason=$2
  shift 2 || true
  # Reste : features ciblées (espace) puis JSON libre optionnel via FEATURES_JSON / EXTRA
  local features_csv=${1-}
  local max_parallel=${2-}
  local head_sha=${3-}
  local extras=${4-}

  local features_json='[]'
  if [ -n "$features_csv" ]; then
    features_json=$(printf '%s' "$features_csv" | tr ',' '\n' | awk 'NF' | jq -R . | jq -s -c .)
  fi

  jq -nc \
    --arg next "$next" \
    --arg reason "$reason" \
    --argjson features "$features_json" \
    --argjson max_parallel "${max_parallel:-2}" \
    --arg head_sha "${head_sha-}" \
    --argjson extras "${extras:-null}" \
    '{
      next_step:$next,
      reason:$reason,
      features:$features,
      max_parallel:$max_parallel,
      head_sha:$head_sha,
      llm:false,
      extras: (if $extras == null then {} else $extras end)
    }'
}

# Claims ouvertes hors [scope:phase-2|deferred — raison≥3] (ligne ou ###),
# aligné max-global-preflight-gate / close-prep / IsaFeatures.parseScopeTag.
isa_all_checked() {
  local isa=$1 open
  open=$(awk '
    BEGIN { fence=0; block_kind="" }
    function scope_kind(s,   tag, kind, rest, reason) {
      if (match(s, /\[scope:[[:space:]]*[A-Za-z0-9_-]+[[:space:]]*[—–-][[:space:]]*[^\]]+\]/) == 0)
        return ""
      tag = substr(s, RSTART, RLENGTH)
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
      if (kind == "human") return "human"
      if (kind == "phase-2") return "phase2"
      if (kind == "deferred") return "deferred"
      return ""
    }
    /^```|^~~~/ { fence = !fence; next }
    fence { next }
    /^###[[:space:]]/ { block_kind = scope_kind($0); next }
    /^#{1,2}[[:space:]]/ { block_kind=""; next }
    # ID claim immédiatement après la case (pas une mention ISC dans Remaining Work).
    /^- \[[ ]\] / {
      if (match($0, /^- \[[ ]\] (\*\*)?(ISC|Bridge)-[A-Za-z0-9._-]+/) == 0) next
      own = scope_kind($0)
      kind = (own != "") ? own : block_kind
      if (kind == "phase2" || kind == "deferred") next
      c++
    }
    END { print c+0 }
  ' "$isa")
  [ "$open" = 0 ]
}

human_open_list() {
  local isa=$1
  "$HERE/human-tick-pr.sh" candidates "$isa" 2>/dev/null || true
}

cmd_decide() {
  local isa="" state="" branch="" repo="" cache="" \
    max_parallel=$DEFAULT_MAX_PARALLEL max_retries=$DEFAULT_MAX_RETRIES \
    head_sha=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --state) state=$2; shift 2 ;;
      --branch) branch=$2; shift 2 ;;
      --repo-dir) repo=$2; shift 2 ;;
      --cache-dir) cache=$2; shift 2 ;;
      --max-parallel) max_parallel=$2; shift 2 ;;
      --max-retries) max_retries=$2; shift 2 ;;
      --head-sha) head_sha=$2; shift 2 ;;
      --json) shift ;; # sortie toujours JSON (compat)
      -h|--help) usage ;;
      *) die "decide : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "decide : --isa requis (fichier)"
  [ -n "$state" ] && [ -f "$state" ] || die "decide : --state requis (fichier JSON)"
  require_jq
  [[ "$max_parallel" =~ ^[0-9]+$ ]] && [ "$max_parallel" -ge 1 ] && [ "$max_parallel" -le 16 ] \
    || die "decide : --max-parallel invalide (1–16)"
  [[ "$max_retries" =~ ^[0-9]+$ ]] && [ "$max_retries" -ge 1 ] && [ "$max_retries" -le 10 ] \
    || die "decide : --max-retries invalide"

  case "${branch:-}" in
    main|master) die "decide : branche interdite ($branch)" ;;
  esac

  if [ -z "$head_sha" ]; then
    head_sha=$(state_get "$state" '.head_sha' "")
  fi
  if [ -z "$head_sha" ] && [ -n "$repo" ] && [ -d "$repo" ]; then
    head_sha=$(git -C "$repo" rev-parse HEAD 2>/dev/null || true)
  fi

  local last_stop
  last_stop=$(state_get "$state" '.last_stop' "")
  last_stop=${last_stop,,}

  # --- Stops durs (pas de relance) — P4 distingue timeout/oom/quota ---
  case "$last_stop" in
    quota|limit)
      emit_decision stop-quota "last_stop=$last_stop" "" "$max_parallel" "$head_sha"
      return 0
      ;;
    timeout|124)
      emit_decision stop-timeout "hard-stop:$last_stop" "" "$max_parallel" "$head_sha"
      return 0
      ;;
    oom|137)
      emit_decision stop-oom "hard-stop:$last_stop" "" "$max_parallel" "$head_sha"
      return 0
      ;;
    retry-cap|retry_cap)
      emit_decision stop-retry-cap "last_stop=retry-cap" "" "$max_parallel" "$head_sha"
      return 0
      ;;
  esac

  local -a feats=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    feats+=("$f")
  done < <(feature_list "$isa")
  [ "${#feats[@]}" -gt 0 ] || die "decide : aucune feature dans l'ISA"

  # Plafond retries avant close_prep DONE (stops durs > pipeline-complete)
  local capped_csv=""
  for f in "${feats[@]}"; do
    local retries st_build st_v st_m
    retries=$(cell_retries "$state" "$f")
    [[ "$retries" =~ ^[0-9]+$ ]] || retries=0
    st_build=$(cell_status "$state" "$f" build)
    st_v=$(verify_feature_status "$state" "$cache" "$isa" "$f" "$repo")
    st_m=$(max_feature_status "$state" "$cache" "$isa" "$f" "$repo")
    if [ "$retries" -ge "$max_retries" ]; then
      if [ "$st_build" = BLOCK ] || [ "$st_v" = BLOCK ] || [ "$st_m" = BLOCK ]; then
        if [ -z "$capped_csv" ]; then capped_csv="$f"; else capped_csv="$capped_csv,$f"; fi
      fi
    fi
  done
  if [ -n "$capped_csv" ]; then
    emit_decision stop-retry-cap "max-retries=$max_retries" "$capped_csv" "$max_parallel" "$head_sha"
    return 0
  fi

  local close_prep
  close_prep=$(norm_status "$(state_get "$state" '.close_prep' PENDING)")
  if [ "$close_prep" = DONE ]; then
    emit_decision "done" "pipeline-complete" "" "$max_parallel" "$head_sha"
    return 0
  fi

  # Vera / Serena au HEAD courant : PASS exige sha ancré == head_sha (si fourni)
  local vera_st serena_st vera_sha serena_sha
  vera_st=$(norm_status "$(state_get "$state" '.vera.status' PENDING)")
  serena_st=$(norm_status "$(state_get "$state" '.serena.status' PENDING)")
  vera_sha=$(state_get "$state" '.vera.sha' "")
  serena_sha=$(state_get "$state" '.serena.sha' "")

  if [ -n "$head_sha" ] && [ "$vera_st" = PASS ]; then
    if [ -z "$vera_sha" ] || [ "$vera_sha" != "$head_sha" ]; then
      vera_st=PENDING
    fi
  fi
  if [ -n "$head_sha" ] && [ "$serena_st" = PASS ]; then
    if [ -z "$serena_sha" ] || [ "$serena_sha" != "$head_sha" ]; then
      serena_st=PENDING
    fi
  fi

  # Quota / timeout / OOM sur vera/serena (P4)
  case "$vera_st" in
    QUOTA)
      emit_decision stop-quota "vera=quota" "" "$max_parallel" "$head_sha"; return 0 ;;
    TIMEOUT)
      emit_decision stop-timeout "vera=hard-stop:TIMEOUT" "" "$max_parallel" "$head_sha"; return 0 ;;
    OOM)
      emit_decision stop-oom "vera=hard-stop:OOM" "" "$max_parallel" "$head_sha"; return 0 ;;
  esac
  case "$serena_st" in
    QUOTA)
      emit_decision stop-quota "serena=quota" "" "$max_parallel" "$head_sha"; return 0 ;;
    TIMEOUT)
      emit_decision stop-timeout "serena=hard-stop:TIMEOUT" "" "$max_parallel" "$head_sha"; return 0 ;;
    OOM)
      emit_decision stop-oom "serena=hard-stop:OOM" "" "$max_parallel" "$head_sha"; return 0 ;;
  esac

  if [ "$vera_st" != PASS ]; then
    emit_decision vera "vera!=PASS ($vera_st)" "" "$max_parallel" "$head_sha"
    return 0
  fi
  if [ "$serena_st" != PASS ]; then
    emit_decision serena "serena!=PASS ($serena_st)" "" "$max_parallel" "$head_sha"
    return 0
  fi

  # Classer features : build / verify / max
  local need_build="" need_verify="" need_max=""
  local all_build_pass=1 all_verify_pass=1 all_max_pass=1
  for f in "${feats[@]}"; do
    local cur_hash stored_hash bst vst mst
    cur_hash=$(feature_isc_hash "$isa" "$f" "$repo")
    stored_hash=$(cell_hash "$state" "$f")
    bst=$(cell_status "$state" "$f" build)
    # Hash ISC changé → build/verify/max périmés
    if [ -n "$stored_hash" ] && [ -n "$cur_hash" ] && [ "$stored_hash" != "$cur_hash" ]; then
      bst=PENDING
      vst=PENDING
      mst=PENDING
    else
      vst=$(verify_feature_status "$state" "$cache" "$isa" "$f" "$repo")
      mst=$(max_feature_status "$state" "$cache" "$isa" "$f" "$repo")
    fi

    case "$bst" in
      PASS) ;;
      QUOTA)
        emit_decision stop-quota "build:$f=quota" "$f" "$max_parallel" "$head_sha"; return 0 ;;
      TIMEOUT)
        emit_decision stop-timeout "build:$f=hard-stop:TIMEOUT" "$f" "$max_parallel" "$head_sha"; return 0 ;;
      OOM)
        emit_decision stop-oom "build:$f=hard-stop:OOM" "$f" "$max_parallel" "$head_sha"; return 0 ;;
      *)
        all_build_pass=0
        if [ -z "$need_build" ]; then need_build="$f"; else need_build="$need_build,$f"; fi
        ;;
    esac

    if [ "$bst" = PASS ]; then
      case "$vst" in
        PASS) ;;
        QUOTA)
          emit_decision stop-quota "verify:$f=quota" "$f" "$max_parallel" "$head_sha"; return 0 ;;
        TIMEOUT)
          emit_decision stop-timeout "verify:$f=hard-stop:TIMEOUT" "$f" "$max_parallel" "$head_sha"; return 0 ;;
        OOM)
          emit_decision stop-oom "verify:$f=hard-stop:OOM" "$f" "$max_parallel" "$head_sha"; return 0 ;;
        *)
          all_verify_pass=0
          if [ -z "$need_verify" ]; then need_verify="$f"; else need_verify="$need_verify,$f"; fi
          ;;
      esac
    else
      all_verify_pass=0
    fi

    if [ "$bst" = PASS ] && [ "$vst" = PASS ]; then
      case "$mst" in
        PASS) ;;
        QUOTA)
          emit_decision stop-quota "max:$f=quota" "$f" "$max_parallel" "$head_sha"; return 0 ;;
        TIMEOUT)
          emit_decision stop-timeout "max:$f=hard-stop:TIMEOUT" "$f" "$max_parallel" "$head_sha"; return 0 ;;
        OOM)
          emit_decision stop-oom "max:$f=hard-stop:OOM" "$f" "$max_parallel" "$head_sha"; return 0 ;;
        *)
          all_max_pass=0
          if [ -z "$need_max" ]; then need_max="$f"; else need_max="$need_max,$f"; fi
          ;;
      esac
    else
      all_max_pass=0
    fi
  done

  # ISC [scope:human] : freinent max-global / close (pas build/verify/max-feature).
  local humans
  humans=$(human_open_list "$isa" | tr '\n' ' ' | sed 's/[[:space:]]*$//')

  if [ -n "$need_build" ]; then
    emit_decision build-parallel "features sans build signé" "$need_build" "$max_parallel" "$head_sha"
    return 0
  fi
  if [ -n "$need_verify" ]; then
    # Humains ouverts : on laisse verify avancer (pause avant max-global seulement).
    emit_decision verify-parallel "features sans verify 3/3" "$need_verify" "$max_parallel" "$head_sha"
    return 0
  fi
  if [ -n "$need_max" ]; then
    emit_decision max-parallel "features sans Max PASS" "$need_max" "$max_parallel" "$head_sha"
    return 0
  fi

  # Humains ouverts après Max/feature : pause AVANT max-global.
  # FullRunPreflight refuse Max global tant qu'une claim [scope:human] est ouverte.
  if [ -n "$humans" ]; then
    local extras
    extras=$(jq -nc --arg h "$humans" '{human_iscs: ($h | split(" ") | map(select(length>0)))}')
    emit_decision pause-human "scope:human ouvertes (avant max-global)" "" "$max_parallel" "$head_sha" "$extras"
    return 0
  fi

  local max_global
  max_global=$(norm_status "$(state_get "$state" '.max_global' PENDING)")
  if [ "$all_max_pass" -eq 1 ] && [ "$max_global" != PASS ]; then
    case "$max_global" in
      QUOTA)
        emit_decision stop-quota "max-global=quota" "" "$max_parallel" "$head_sha"; return 0 ;;
      TIMEOUT)
        emit_decision stop-timeout "max-global=hard-stop:TIMEOUT" "" "$max_parallel" "$head_sha"; return 0 ;;
      OOM)
        emit_decision stop-oom "max-global=hard-stop:OOM" "" "$max_parallel" "$head_sha"; return 0 ;;
      *)
        emit_decision max-global "tous Max/feature PASS ; Max global manquant" "" "$max_parallel" "$head_sha"
        return 0
        ;;
    esac
  fi

  # Tout auto PASS, ISA closeable (phase-2/deferred exclus), pas de human → close-prep
  if [ "$all_build_pass" -eq 1 ] && [ "$all_verify_pass" -eq 1 ] && [ "$all_max_pass" -eq 1 ] \
    && [ "$max_global" = PASS ] && isa_all_checked "$isa"; then
    emit_decision close-prep "ISA closeable (phase-2/deferred exclus) + Max global PASS ; close déterministe" "" "$max_parallel" "$head_sha"
    return 0
  fi

  # Fallback explicite
  emit_decision pause-human "état ambigu ; intervention Papa" "" "$max_parallel" "$head_sha"
}

main() {
  local cmd=${1-}
  [ -n "$cmd" ] || usage
  shift || true
  case "$cmd" in
    decide) cmd_decide "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
