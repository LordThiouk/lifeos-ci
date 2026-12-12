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
#   2. Aucune claim ouverte (- [ ]) hors [scope:human — …] valide (ISC, ANTI, …).
#   3. Aucune [scope:human] ouverte.
#   4. Chaque [scope:human] cochée a une preuve HUMAIN … [human-sig:…] en ## Verification.
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
fail() { printf '%s: REFUS Max global — %s\n' "$PROG" "$*" >&2; exit 1; }

# Marqueur scope:human valide (mot + raison ≥3), aligné IsaFeatures / FullRunCarry.
SCOPE_HUMAN_RE='\[scope:[[:space:]]*human[[:space:]]*[—–-][[:space:]]*[^]]{3,}\]'

list_atomic_features() {
  local isa=$1
  awk '
    BEGIN { inf = 0 }
    /^##[ \t]+Features[ \t]*$/ { inf = 1; next }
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

  local -a missing=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    f=$(normalize_feat "$f")
    if [ -z "${covered[$f]:-}" ]; then
      missing+=("$f")
    fi
  done < <(list_atomic_features "$isa")

  if [ "${#missing[@]}" -gt 0 ]; then
    fail "preflight_feature=$pf omet feature(s) : ${missing[*]} (union incomplète → risque de masquer des ISC)"
  fi

  # --- 2–4. Claims ouvertes / human (ISA entière, hors fenced code) ---
  # Parse via sed/grep (bash ERE ne gère pas (?:…) non-capturant).
  local -a open_auto=() open_human=() human_no_sig=()
  local line id fence=0
  local -A human_checked=()

  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      \`\`\`*|~~~*)
        if [ "$fence" -eq 1 ]; then fence=0; else fence=1; fi
        continue
        ;;
    esac
    [ "$fence" -eq 0 ] || continue

    id=$(printf '%s\n' "$line" | sed -n 's/^[[:space:]]*-[[:space:]]\[[[:space:]]\][[:space:]]\{1,\}\*\?\([A-Za-z][A-Za-z0-9_.-]*\).*/\1/p')
    if [ -n "$id" ]; then
      if echo "$line" | grep -Eqi "$SCOPE_HUMAN_RE"; then
        open_human+=("$id")
      else
        open_auto+=("$id")
      fi
      continue
    fi
    id=$(printf '%s\n' "$line" | sed -n 's/^[[:space:]]*-[[:space:]]\[[xX]\][[:space:]]\{1,\}\*\?\([A-Za-z][A-Za-z0-9_.-]*\).*/\1/p')
    if [ -n "$id" ] && echo "$line" | grep -Eqi "$SCOPE_HUMAN_RE"; then
      human_checked["$id"]=1
    fi
  done < "$isa"

  if [ "${#open_auto[@]}" -gt 0 ]; then
    fail "claim(s) ouverte(s) hors scope:human (ISA entière) : ${open_auto[*]}"
  fi
  if [ "${#open_human[@]}" -gt 0 ]; then
    fail "claim(s) [scope:human] encore ouverte(s) : ${open_human[*]} (pause-human requis avant Max global)"
  fi

  for id in "${!human_checked[@]}"; do
    if ! grep -Eq "^[[:space:]]*-[[:space:]]*(\*\*)?${id}(\*\*)?[[:space:]]*:.*\[human-sig:" "$isa"; then
      human_no_sig+=("$id")
    fi
  done
  if [ "${#human_no_sig[@]}" -gt 0 ]; then
    fail "claim(s) [scope:human] cochée(s) sans [human-sig:…] en Verification : ${human_no_sig[*]}"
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
