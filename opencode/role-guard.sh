#!/usr/bin/env bash
# Garde-fous de rôle par étape et par sous-agent du pipeline lifeos-ci.
#
#   role-guard.sh step <agent> <target_agent> <chain_phase> <stop_after_step>
#   role-guard.sh allowed-path --role <serena|vera> --path <rel> [--isa <rel>]
#   role-guard.sh paths --role <serena|vera> --repo DIR --base SHA [--head SHA] [--isa REL]
#   role-guard.sh worktree --role <serena|vera> --repo DIR --base SHA [--isa REL]
#
# Règles :
#  - une étape n'est menée que par les sous-agents dédiés (mapping FullRunPipeline) :
#    target_agent est OBLIGATOIRE pour tout agent d'étape (sauf `task`), jamais de
#    repli sur l'agent principal par défaut ;
#  - Serena/Vera (plan) ne peuvent modifier que l'ISA et les fichiers de plan/doc
#    (Markdown/texte) : jamais de code produit (src/, tests/, scripts, configs…).
set -euo pipefail

rg_error() { printf '::error::%s\n' "$1" >&2; }

rg_git() {
  git -c safe.directory='*' -c core.hooksPath=/dev/null -c core.fsmonitor=false "$@"
}

rg_cmd_step() {
  local agent="${1:-}" target="${2:-}" phase="${3:-}" stop="${4:-}"
  [ -n "$agent" ] || { rg_error "role-guard : agent vide"; return 2; }
  rg_bad() {
    rg_error "garde-fou de rôle : $1 (agent=$agent target=$target phase=$phase stop=$stop)"
    return 1
  }
  case "$agent" in
    task)
      return 0
      ;;
    serena)
      case "$target" in Architect|Serena) ;; *) rg_bad "Serena doit être menée par Architect" || return 1 ;; esac
      case "$phase" in ''|plan) ;; *) rg_bad "Serena n'appartient qu'à la phase plan" || return 1 ;; esac
      case "$stop" in ''|3|serena) ;; *) rg_bad "Serena n'appartient qu'à l'étape 3" || return 1 ;; esac
      ;;
    vera)
      case "$target" in Algorithm|Vera) ;; *) rg_bad "Vera doit être menée par Algorithm/Vera (target_agent obligatoire)" || return 1 ;; esac
      case "$phase" in ''|plan) ;; *) rg_bad "Vera n'appartient qu'à la phase plan" || return 1 ;; esac
      case "$stop" in ''|2|vera) ;; *) rg_bad "Vera n'appartient qu'à l'étape 2" || return 1 ;; esac
      ;;
    aditi-ui|engineer|anvil|forge-code)
      case "$agent:$target" in
        aditi-ui:Designer|aditi-ui:Aditi|engineer:Engineer|anvil:Anvil|forge-code:Forge) ;;
        *) rg_bad "couple agent/cible build incohérent" || return 1 ;;
      esac
      case "$phase" in ''|build) ;; *) rg_bad "agent build hors phase build" || return 1 ;; esac
      case "$stop" in ''|4|build) ;; *) rg_bad "agent build hors étape 4" || return 1 ;; esac
      ;;
    code-review)
      case "$target" in code-reviewer) ;; *) rg_bad "code-review exige code-reviewer" || return 1 ;; esac
      case "$phase" in ''|verify) ;; *) rg_bad "code-review hors phase verify" || return 1 ;; esac
      case "$stop" in ''|5|verify) ;; *) rg_bad "code-review hors étape 5" || return 1 ;; esac
      ;;
    silas)
      case "$target" in Silas) ;; *) rg_bad "silas exige Silas" || return 1 ;; esac
      case "$phase" in ''|verify) ;; *) rg_bad "silas hors phase verify" || return 1 ;; esac
      case "$stop" in ''|5|verify) ;; *) rg_bad "silas hors étape 5" || return 1 ;; esac
      ;;
    forge-audit)
      case "$target" in Forge) ;; *) rg_bad "forge-audit exige Forge" || return 1 ;; esac
      case "$phase" in ''|verify) ;; *) rg_bad "forge-audit hors phase verify" || return 1 ;; esac
      case "$stop" in ''|5|verify) ;; *) rg_bad "forge-audit hors étape 5" || return 1 ;; esac
      ;;
    max)
      case "$target" in Max) ;; *) rg_bad "max exige Max" || return 1 ;; esac
      case "$phase" in verify|close) ;; *) rg_bad "max hors phase verify/close" || return 1 ;; esac
      case "$stop" in 6|7) ;; *) rg_bad "max hors étape 6/7" || return 1 ;; esac
      ;;
    *)
      # Fail-closed : un agent d'étape inconnu n'a pas de sous-agent dédié prouvable,
      # donc c'est l'agent principal par défaut qui ferait le travail. Seul `task`
      # (agent libre, traité plus haut) est exempté.
      rg_bad "agent d'étape inconnu : aucun sous-agent dédié défini" || return 1
      ;;
  esac
  return 0
}

rg_allowed_path() {
  local role="${1-}" path="${2-}" isa="${3-}"
  case "$role" in serena|vera) ;; *) rg_error "rôle plan attendu (serena|vera) : $role"; return 2 ;; esac
  path="${path#./}"
  isa="${isa#./}"
  [ -n "$path" ] || return 1
  if [ -n "$isa" ] && [ "$path" = "$isa" ]; then
    return 0
  fi
  local base="${path##*/}"
  if [ "$base" = "ISA.md" ]; then
    return 0
  fi
  # Documents/plans uniquement : Markdown ou texte. Tout le reste (src, tests,
  # scripts, configs, binaires, JSON…) est du code produit ou de la config.
  case "$path" in
    *.md|*.markdown|*.txt|*.rst) return 0 ;;
  esac
  return 1
}

rg_check_list() {
  local role="$1" isa="$2" bad=0 p
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if ! rg_allowed_path "$role" "$p" "$isa"; then
      rg_error "garde-fou de rôle ($role) : modification hors ISA/plan/doc refusée : $p"
      bad=1
    fi
  done
  return "$bad"
}

rg_cmd_paths() {
  local role="" repo="" base="" head="" isa=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --role) role="${2-}"; shift 2 ;;
      --repo) repo="${2-}"; shift 2 ;;
      --base) base="${2-}"; shift 2 ;;
      --head) head="${2-}"; shift 2 ;;
      --isa) isa="${2-}"; shift 2 ;;
      *) rg_error "paths : option inconnue : $1"; return 2 ;;
    esac
  done
  [ -n "$role" ] && [ -n "$repo" ] && [ -d "$repo" ] \
    || { rg_error "paths : --role et --repo requis"; return 2; }
  [ -n "$base" ] || base="HEAD"
  [ -n "$head" ] || head="HEAD"
  rg_git -C "$repo" cat-file -e "$base^{commit}" 2>/dev/null \
    || { rg_error "paths : base introuvable : $base"; return 2; }
  rg_git -C "$repo" cat-file -e "$head^{commit}" 2>/dev/null \
    || { rg_error "paths : tête introuvable : $head"; return 2; }
  rg_git -C "$repo" diff --name-only "$base" "$head" | rg_check_list "$role" "$isa"
}

rg_cmd_worktree() {
  local role="" repo="" base="" isa=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --role) role="${2-}"; shift 2 ;;
      --repo) repo="${2-}"; shift 2 ;;
      --base) base="${2-}"; shift 2 ;;
      --isa) isa="${2-}"; shift 2 ;;
      *) rg_error "worktree : option inconnue : $1"; return 2 ;;
    esac
  done
  [ -n "$role" ] && [ -n "$repo" ] && [ -d "$repo" ] \
    || { rg_error "worktree : --role et --repo requis"; return 2; }
  [ -n "$base" ] || base="HEAD"
  rg_git -C "$repo" cat-file -e "$base^{commit}" 2>/dev/null \
    || { rg_error "worktree : base introuvable : $base"; return 2; }
  local bad=0
  # Commits de l'agent depuis la base + arbre de travail (index et non suivi).
  {
    rg_git -C "$repo" diff --name-only "$base" -- 2>/dev/null || true
    rg_git -C "$repo" diff --cached --name-only -- 2>/dev/null || true
    rg_git -C "$repo" ls-files --others --exclude-standard 2>/dev/null || true
  } | sort -u | rg_check_list "$role" "$isa" || bad=$?
  return "$bad"
}

usage() {
  cat >&2 <<'USAGE'
usage: role-guard.sh step <agent> <target_agent> <chain_phase> <stop_after_step>
       role-guard.sh allowed-path --role <serena|vera> --path <rel> [--isa <rel>]
       role-guard.sh paths --role <serena|vera> --repo DIR --base SHA [--head SHA] [--isa REL]
       role-guard.sh worktree --role <serena|vera> --repo DIR --base SHA [--isa REL]
USAGE
}

main() {
  local cmd="${1:-}"
  shift || true
  case "$cmd" in
    step) rg_cmd_step "$@" ;;
    allowed-path)
      local role="" path="" isa=""
      while [ "$#" -gt 0 ]; do
        case "$1" in
          --role) role="${2-}"; shift 2 ;;
          --path) path="${2-}"; shift 2 ;;
          --isa) isa="${2-}"; shift 2 ;;
          *) rg_error "allowed-path : option inconnue : $1"; return 2 ;;
        esac
      done
      rg_allowed_path "$role" "$path" "$isa"
      ;;
    paths) rg_cmd_paths "$@" ;;
    worktree) rg_cmd_worktree "$@" ;;
    *) usage; return 2 ;;
  esac
}

main "$@"
