#!/usr/bin/env bash
# Porte fail-closed Max global quand preflight_feature scope le FullRunPreflight.
#
# Contexte (Bug A / PR #99) : feature="" (prompt ISA entière) + preflight_feature=F1+F2…
# pour contourner progress_fp=feature-scoped. Sans cette porte, --feature au préflight
# ne voit QUE l'union : une ISC ouverte / ANTI ouverte / human non signée HORS union
# passerait silencieusement.
#
#   max-global-preflight-gate.sh check --isa I --preflight-feature F1+F2
#     → exit 0 OK ; 1 refus fail-closed (stderr explicite) ; 2 usage
#   max-global-preflight-gate.sh features --isa I
#     → features atomiques de l'ISA, une par ligne (aucun regroupement)
#
# Règles (toutes obligatoires) :
#   1. Chaque feature atomique de ## Features apparaît dans preflight_feature.
#   2. Aucune claim ouverte (- [ ]) hors exclusion de périmètre build LifeOS :
#      [scope:human|phase-2|deferred — raison] (ligne ou titre ###) — aligné
#      IsaFeatures.parseScopeTag / FullRunPreflight (open_in_scope).
#   3. Aucune [scope:human] ouverte.
#   4. Chaque [scope:human] cochée a une preuve HUMAIN avec [human-sig:hmac-sha256:hex].
# Tombstones DROPPED restent `- [ ]` + `[scope:phase-2 — …]` (ISA SKILL) : exclus ici,
# jamais cochés par le build. Remaining Work / bulletins hors ID claim LifeOS ignorés.
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
fail() { printf '%s: REFUS Max global — %s\n' "$PROG" "$*" >&2; exit 1; }

# Signature HUMAIN réelle (grep -E ; pas un placeholder type pas-un-hmac).
# Au moins 8 hex (fixtures courtes ok) ; refuse tout non-hex après hmac-sha256:.
# (scopes build détectés en awk inline dans scan_claims — aligné IsaFeatures / human-tick.)
HUMAN_SIG_RE='\[human-sig:hmac-sha256:[0-9a-fA-F]{8,}\]'

list_atomic_features() {
  local isa=$1
  # Accepte `## Features` et `## Features (…)` / suffixe libre.
  awk '
    BEGIN { inf = 0 }
    /^##[ \t]+Features([ \t(]|$)/ { inf = 1; next }
    inf && /^##[ \t]+/ { inf = 0; next }
    inf && /^###[ \t]+F[0-9]+(\.[0-9]+)?[ \t]*[·\-–—]/ {
      if (match($0, /F[0-9]+(\.[0-9]+)?/)) print substr($0, RSTART, RLENGTH)
    }
  ' "$isa"
}

normalize_feat() {
  local f=${1-}
  f=${f^^}
  f=${f//[[:space:]]/}
  case "$f" in
    F*) printf '%s' "$f" ;;
    [0-9]*) printf 'F%s' "$f" ;;
    *) printf '%s' "$f" ;;
  esac
}

# Extrait id + état (open|checked) + kind (auto|human|phase2|deferred) pour chaque claim.
# kind vient du marqueur sur la ligne OU sur le titre ### du bloc (IsaFeatures).
# IDs : uniquement formes claim LifeOS (ISC-*, ANTI-*, A<digits>…) — ignore Remaining Work.
scan_claims() {
  local isa=$1
  # Regex scope en dur dans awk (évite warning -v « \[ treated as plain [ »).
  awk '
    BEGIN { fence=0; block_kind="" }
    # Aligné IsaFeatures.parseScopeTag : kind ∈ {human,phase-2,deferred} + raison ≥ 3.
    # Attention : kind peut contenir des tirets (phase-2) — ne pas couper sur le 1er [-—–].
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
    function is_claim_id(id) {
      # LifeOS : ISC-… / ANTI-… / A1 / A1.2 / ISC-PD-1 — pas « Gel », « Phase », …
      return (id ~ /^(ISC|ANTI)(-|$)/ || id ~ /^A[0-9]/)
    }
    /^```|^~~~/ { fence = !fence; next }
    fence { next }
    /^###[[:space:]]/ {
      block_kind = scope_kind($0)
      next
    }
    /^#{1,2}[[:space:]]/ { block_kind=""; next }
    {
      line = $0
      # LifeOS CRITERIA_RE : ^\s*[-*] \[[ xX]\]  — tiret OU astérisque.
      # Espaces optionnels après ] ; ** optionnels autour de l id.
      if (match(line, /^[[:space:]]*[-*][[:space:]]*\[[[:space:]]*\][[:space:]]*(\*\*)?([A-Za-z][A-Za-z0-9_.-]*)(\*\*)?/)) {
        id = line
        sub(/^[[:space:]]*[-*][[:space:]]*\[[[:space:]]*\][[:space:]]*(\*\*)?/, "", id)
        sub(/(\*\*)?([^A-Za-z0-9_.-].*)?$/, "", id)
        if (!is_claim_id(id)) next
        own = scope_kind(line)
        kind = (own != "") ? own : block_kind
        if (kind == "") kind = "auto"
        print "open\t" id "\t" kind
        next
      }
      if (match(line, /^[[:space:]]*[-*][[:space:]]*\[[xX]\][[:space:]]*(\*\*)?([A-Za-z][A-Za-z0-9_.-]*)(\*\*)?/)) {
        id = line
        sub(/^[[:space:]]*[-*][[:space:]]*\[[xX]\][[:space:]]*(\*\*)?/, "", id)
        sub(/(\*\*)?([^A-Za-z0-9_.-].*)?$/, "", id)
        if (!is_claim_id(id)) next
        own = scope_kind(line)
        kind = (own != "") ? own : block_kind
        if (kind == "") kind = "auto"
        print "checked\t" id "\t" kind
        next
      }
    }
  ' "$isa"
}

has_valid_human_sig() {
  local isa=$1 id=$2
  # Ligne Verification : - [**]ID[**]: … [human-sig:hmac-sha256:hex…]
  grep -Eq "^[[:space:]]*-[[:space:]]*(\*\*)?${id}(\*\*)?[[:space:]]*:.*${HUMAN_SIG_RE}" "$isa"
}

cmd_check() {
  local isa="" pf=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --preflight-feature) pf=$2; shift 2 ;;
      *) die "check : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] || die "check : --isa fichier requis"
  [ -f "$isa" ] || die "check : ISA introuvable : $isa"
  [ -n "$pf" ] || die "check : --preflight-feature requis"

  # --- 1. Couverture complète des features atomiques ---
  local -A covered=()
  local part
  local IFS='+'
  # shellcheck disable=SC2086
  for part in $pf; do
    IFS=$' \t\n'
    [ -n "$part" ] || continue
    covered["$(normalize_feat "$part")"]=1
  done
  IFS=$' \t\n'

  local -a feats=() missing=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    feats+=("$f")
    f=$(normalize_feat "$f")
    if [ -z "${covered[$f]:-}" ]; then
      missing+=("$f")
    fi
  done < <(list_atomic_features "$isa")

  # Fail-closed : section Features présente mais 0 atomique → couverture vacue.
  if [ "${#feats[@]}" -eq 0 ] && grep -Eq '^##[ \t]+Features([ \t(]|$)' "$isa"; then
    fail "section ## Features présente mais aucune feature atomique (### F…) détectée — couverture vacue refusée"
  fi

  if [ "${#missing[@]}" -gt 0 ]; then
    fail "preflight_feature=$pf omet feature(s) : ${missing[*]} (union incomplète → risque de masquer des ISC)"
  fi

  # --- 2–4. Claims ouvertes / human (ISA entière ; phase-2/deferred exclus) ---
  local -a open_auto=() open_human=() human_no_sig=()
  local state id kind
  local -A human_checked=()

  while IFS=$'\t' read -r state id kind; do
    [ -n "${id:-}" ] || continue
    case "$state" in
      open)
        case "$kind" in
          human) open_human+=("$id") ;;
          phase2|deferred) ;; # hors périmètre build (FullRunPreflight / IsaFeatures)
          *) open_auto+=("$id") ;;
        esac
        ;;
      checked)
        if [ "$kind" = human ]; then
          human_checked["$id"]=1
        fi
        ;;
    esac
  done < <(scan_claims "$isa")

  if [ "${#open_auto[@]}" -gt 0 ]; then
    fail "claim(s) ouverte(s) hors scope:human|phase-2|deferred (ISA entière) : ${open_auto[*]}"
  fi
  if [ "${#open_human[@]}" -gt 0 ]; then
    fail "claim(s) [scope:human] encore ouverte(s) : ${open_human[*]} (pause-human requis avant Max global)"
  fi

  for id in "${!human_checked[@]}"; do
    if ! has_valid_human_sig "$isa" "$id"; then
      human_no_sig+=("$id")
    fi
  done
  if [ "${#human_no_sig[@]}" -gt 0 ]; then
    fail "claim(s) [scope:human] cochée(s) sans [human-sig:hmac-sha256:…] valide : ${human_no_sig[*]}"
  fi

  printf '%s: OK couverture=%s ; 0 claim auto ouverte ; 0 human ouverte ; phase-2/deferred exclus ; human signées OK\n' \
    "$PROG" "$pf" >&2
}

cmd=${1-}
[ -n "$cmd" ] || die "commande requise (check)"
shift || true
case "$cmd" in
  check) cmd_check "$@" ;;
  features)
    if [ "${1-}" != --isa ] || [ ! -f "${2-}" ]; then die "features : --isa fichier requis"; fi
    list_atomic_features "$2" | while IFS= read -r f; do normalize_feat "$f"; echo; done | sort -uV
    ;;
  *) die "commande inconnue : $cmd" ;;
esac
