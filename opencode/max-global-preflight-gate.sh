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
#
# Règles (toutes obligatoires) :
#   1. Chaque feature atomique de ## Features apparaît dans preflight_feature.
#   2. Aucune claim ouverte (- [ ]) hors [scope:human — …] (ligne ou titre ###).
#   3. Aucune [scope:human] ouverte.
#   4. Chaque [scope:human] cochée a une preuve HUMAIN avec [human-sig:hmac-sha256:hex].
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
fail() { printf '%s: REFUS Max global — %s\n' "$PROG" "$*" >&2; exit 1; }

# Marqueur scope:human (aligné human-tick-pr) : awk n'aime pas [^]]{n,} → on s'arrête au tiret.
SCOPE_HUMAN_RE='\[scope:[[:space:]]*[Hh][Uu][Mm][Aa][Nn][[:space:]]*[—–-]'
# Signature HUMAIN réelle (grep -E ; pas un placeholder type pas-un-hmac).
# Au moins 8 hex (fixtures courtes ok) ; refuse tout non-hex après hmac-sha256:.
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

# Extrait id + état (open|checked) + human (0|1) pour chaque claim à case.
# human=1 si marqueur sur la ligne OU sur le titre ### du bloc (comme human-tick-pr).
# IDs acceptent **bold**, espace optionnel après ], ANTI-/ISC-/etc.
scan_claims() {
  local isa=$1
  # Regex scope en dur dans awk (évite warning -v « \[ treated as plain [ »).
  awk '
    BEGIN { fence=0; block_human=0 }
    function is_human(s) {
      return (s ~ /\[scope:[[:space:]]*[Hh][Uu][Mm][Aa][Nn][[:space:]]*[—–-]/)
    }
    /^```|^~~~/ { fence = !fence; next }
    fence { next }
    /^###[[:space:]]/ {
      block_human = is_human($0)
      next
    }
    /^#{1,2}[[:space:]]/ { block_human=0; next }
    {
      line = $0
      # LifeOS CRITERIA_RE : ^\s*[-*] \[[ xX]\]  — tiret OU astérisque.
      # Espaces optionnels après ] ; ** optionnels autour de l id.
      if (match(line, /^[[:space:]]*[-*][[:space:]]*\[[[:space:]]*\][[:space:]]*(\*\*)?([A-Za-z][A-Za-z0-9_.-]*)(\*\*)?/)) {
        id = line
        sub(/^[[:space:]]*[-*][[:space:]]*\[[[:space:]]*\][[:space:]]*(\*\*)?/, "", id)
        sub(/(\*\*)?([^A-Za-z0-9_.-].*)?$/, "", id)
        own = is_human(line)
        hum = (own || block_human) ? 1 : 0
        print "open\t" id "\t" hum
        next
      }
      if (match(line, /^[[:space:]]*[-*][[:space:]]*\[[xX]\][[:space:]]*(\*\*)?([A-Za-z][A-Za-z0-9_.-]*)(\*\*)?/)) {
        id = line
        sub(/^[[:space:]]*[-*][[:space:]]*\[[xX]\][[:space:]]*(\*\*)?/, "", id)
        sub(/(\*\*)?([^A-Za-z0-9_.-].*)?$/, "", id)
        own = is_human(line)
        hum = (own || block_human) ? 1 : 0
        print "checked\t" id "\t" hum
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

  # --- 2–4. Claims ouvertes / human (ISA entière) ---
  local -a open_auto=() open_human=() human_no_sig=()
  local state id hum
  local -A human_checked=()

  while IFS=$'\t' read -r state id hum; do
    [ -n "${id:-}" ] || continue
    case "$state" in
      open)
        if [ "$hum" = 1 ]; then
          open_human+=("$id")
        else
          open_auto+=("$id")
        fi
        ;;
      checked)
        if [ "$hum" = 1 ]; then
          human_checked["$id"]=1
        fi
        ;;
    esac
  done < <(scan_claims "$isa")

  if [ "${#open_auto[@]}" -gt 0 ]; then
    fail "claim(s) ouverte(s) hors scope:human (ISA entière) : ${open_auto[*]}"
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

  printf '%s: OK couverture=%s ; 0 claim auto ouverte ; 0 human ouverte ; human signées OK\n' \
    "$PROG" "$pf" >&2
}

cmd=${1-}
[ -n "$cmd" ] || die "commande requise (check)"
shift || true
case "$cmd" in
  check) cmd_check "$@" ;;
  *) die "commande inconnue : $cmd" ;;
esac
