#!/usr/bin/env bash
# Sortie publique des étapes : privée par défaut, format fermé pour le reste.
#
# Les journaux et résumés de ce dépôt sont PUBLICS, les dépôts cibles ne le sont pas.
# Une étape qui touche au contenu d'une cible commence par :
#
#   . "$TOOLS_DIR/opencode/public-log.sh"
#   pub_private <étape>        # stdout, stderr et résumé partent dans un journal privé
#   pub <champ>=<valeur> ...   # seule ligne qui ressort, champs et valeurs de liste fermée
#
# Ce qui n'est pas prévu ici ne sort pas : un champ inconnu est refusé, une valeur hors
# format devient « ? ». Le détail part dans l'archive privée (archive-private.sh).
# Fichier à sourcer ; il ne change aucune option du shell appelant.

PUB_AGENTS="Algorithm Anvil Architect Artist Designer Engineer Explore Forge ForgeContext General Max Nix \
QATester Rea Serena Silas UIReviewer Vera Code-Reviewer Code-Architect Code-Explorer Code-Simplifier \
Comment-Analyzer Pr-Test-Analyzer Silent-Failure-Hunter Type-Design-Analyzer Task"
PUB_REASONS="agent-non-prouve archive-impossible branche-modifiee cache commandes-refusees conflit \
controle-refuse deja-a-jour depot-non-prive empreinte-vide erreur-modele garde-role gitleaks \
gitleaks-absent gitleaks-panne aucune-commande secret-probable \
modele-suivant plus-de-modele processus-residuels push-impossible quota sans-rapport silence tests-rouges \
temps-ecoule verdict-absent verdict-non-conforme"

_pub_pick() { # <valeur> <liste> : forme canonique si présente, sinon « ? »
  local v="${1,,}" w
  for w in $2; do
    if [ "$v" = "${w,,}" ]; then printf '%s' "$w"; return 0; fi
  done
  printf '?'
}

_pub_match() { # <valeur> <regex>
  if [[ "$1" =~ $2 ]]; then printf '%s' "$1"; else printf '?'; fi
}

# Rend « champ=valeur » validé ; code 1 pour un champ inconnu (jamais affiché).
_pub_field() {
  local k="${1%%=*}" v="${1#*=}" out
  case "$k" in
    etape) out=$(_pub_match "$v" '^[a-z0-9-]{1,40}$') ;;
    agent) out=$(_pub_pick "$v" "$PUB_AGENTS") ;;
    modele) out=$(_pub_match "$v" '^(opencode/[a-z0-9.-]{1,60}|cache)$') ;;
    statut) out=$(_pub_pick "$v" "ok quota timeout vide erreur verdict_fail en-cours archive chiffre") ;;
    verdict) out=$(_pub_pick "$v" "PASS BLOCK absent") ;;
    raison) out=$(_pub_pick "$v" "$PUB_REASONS") ;;
    isc) out=$(_pub_match "$v" '^[0-9]{1,5}/[0-9]{1,5}$') ;;
    code|commits|commandes|duree_s|erreurs|features|fichiers|masquages|outils|pass|fail|passed|failed|skipped|residus|sessions|tentative)
      out=$(_pub_match "$v" '^[0-9]{1,7}$') ;;
    *) return 1 ;;
  esac
  printf '%s=%s' "$k" "$out"
}

_pub_emit() { # <préfixe> champ=valeur...
  local prefix="$1" line="" f v
  shift
  for f in "$@"; do
    if v=$(_pub_field "$f"); then line+=" · $v"; fi
  done
  line="${line# · }"
  if [ -n "${PUB_STEP:-}" ]; then line="étape=$PUB_STEP · $line"; fi
  # shellcheck disable=SC2261 # 8 = stdout public, ouvert par pub_private
  if { true >&8; } 2>/dev/null; then
    printf '%s%s\n' "$prefix" "$line" >&8
  else
    printf '%s%s\n' "$prefix" "$line"
  fi
  if [ -n "${PUB_SUMMARY:-}" ]; then printf -- '- %s\n' "$line" >> "$PUB_SUMMARY" 2>/dev/null || true; fi
}
pub() { _pub_emit '[public] ' "$@"; }
pub_error() { _pub_emit '::error::' "$@"; }

# Masque un secret : la commande doit atteindre le runner, jamais le journal privé.
pub_mask() {
  [ -n "${1:-}" ] || return 0
  printf '::add-mask::%s\n' "$1" >&8
}

# Nettoyage de l'étape, exécuté avant la ligne de fin (remplace un trap EXIT local).
pub_on_exit() { PUB_CLEANUP="$1"; }

_pub_exit() {
  local rc="$1"
  trap - EXIT
  if [ -n "${PUB_CLEANUP:-}" ]; then eval "$PUB_CLEANUP" || true; fi
  if [ "$rc" -eq 0 ]; then
    pub statut=ok "duree_s=$(( $(date +%s) - PUB_T0 ))"
  else
    pub_error statut=erreur "code=$rc" "duree_s=$(( $(date +%s) - PUB_T0 ))"
  fi
  exit "$rc"
}

# Coupe la sortie publique. Échec fermé : sans journal privé, l'étape s'arrête muette.
pub_private() {
  local step="${1:-}"
  [[ "$step" =~ ^[a-z0-9-]{1,40}$ ]] || { echo "::error::étape publique mal nommée"; exit 70; }
  PUB_DIR="${PUB_DIR:-${RUNNER_TEMP:-}/private-logs}"
  case "$PUB_DIR" in /private-logs) echo "::error::RUNNER_TEMP absent"; exit 70 ;; esac
  if ! ( umask 077; mkdir -p "$PUB_DIR" && : >> "$PUB_DIR/$step.log" ) 2>/dev/null; then
    echo "::error::journal privé impossible : étape arrêtée"
    exit 70
  fi
  PUB_STEP="$step"
  PUB_T0=$(date +%s)
  PUB_SUMMARY="${GITHUB_STEP_SUMMARY:-}"
  PUB_CLEANUP=""
  exec 8>&1
  exec >> "$PUB_DIR/$step.log" 2>&1
  if [ -n "$PUB_SUMMARY" ]; then export GITHUB_STEP_SUMMARY="$PUB_DIR/$step.resume.md"; fi
  trap '_pub_exit $?' EXIT
}
