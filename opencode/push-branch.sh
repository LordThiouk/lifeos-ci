#!/usr/bin/env bash
# Réconciliation d'une branche d'agent avec son distant avant push, puis push (jamais de force).
#
#   push-branch.sh --repo DIR --branch BR --base SHA --remote URL --backup-branch BR2 [options]
#
# Cas :
#  - la branche distante est un ancêtre de HEAD : avance rapide, rien ne change ;
#  - sinon, l'origine est décidée AVANT tout rebase : si TOUS les commits présents seulement
#    à distance sont connus du démon de sauvegarde de CE run (SHA notés dans son état, jamais
#    un message de commit qu'un agent peut imiter), l'arbre final de l'agent fait foi, que le
#    rebase puisse réussir ou non : pas de rebase, fusion `-s ours` du distant dans HEAD —
#    l'historique sauvegardé reste visible —, arbre vérifié identique à celui de l'agent
#    (refus sinon), puis push en avance rapide ;
#  - sinon (au moins un commit étranger présent seulement à distance, ou état du démon absent,
#    vide ou illisible : l'origine n'est pas prouvée) : rebase sur le distant ; s'il réussit
#    on le garde, sinon rien n'est écrasé et les commits de l'agent partent sur une branche
#    de secours après les MÊMES contrôles que le push normal (gitleaks sur la plage complète,
#    garde de destination, main/master interdits, ancêtre du SHA de départ, clé ISA), et la
#    commande sort en échec en nommant cette branche.
#
# Options :
#   --repo DIR            dépôt de travail
#   --branch BR           branche de travail (déjà courante dans le dépôt)
#   --base SHA            SHA de départ du run (ancêtre attendu de HEAD)
#   --remote URL          distant (jamais un jeton dans l'URL)
#   --backup-branch BR2   branche de secours (nom du job et identifiant du run dedans)
#   --refspec R           défaut HEAD:refs/heads/<branche>
#   --state-dir DIR       état du démon wip (pushed, pushed.log) : preuve d'origine
#   --repo-name NOM       défaut : nom du dossier du dépôt (garde de destination)
#   --lifeos-write BOOL   défaut false
#   --guard CHEMIN        lifeos-guard.sh (garde de destination)
#   --gitleaks CHEMIN     binaire gitleaks
#   --gl-config FICHIER   config gitleaks optionnelle
#   --gl-ignore DIR       ignores gitleaks optionnels
#   --isa-key-file F      clé ISA à ne jamais retrouver dans les commits
#   --ctl-timeout SEC     borne des contrôles (défaut 180)
#
# Codes de sortie : 0 push fait ; 1 contrôle ou push refusé ; 10 conflit étranger et
# secours poussé ; 11 secours bloqué par un contrôle ; 12 push du secours refusé.
# Aucun secret, jeton, contenu ni nom de fichier n'est affiché ; le jeton de push n'est
# jamais un argument ni dans une URL (il passe par l'environnement git de l'appelant,
# variables GIT_CONFIG_*, seules transmises au git réseau).
set +x
set -uo pipefail

repo="" branch="" base="" remote="" backup="" refspec="" state_dir=""
repo_name="" lifeos_write=false guard="" gl="" gl_config="" gl_ignore=""
isa_key_file="" ctl_timeout=180 work=""

usage() {
  echo "usage: push-branch.sh --repo DIR --branch BR --base SHA --remote URL --backup-branch BR2 [options]" >&2
  return 2
}
log() { printf 'push-branch : %s\n' "$*"; }
err() { printf 'push-branch : %s\n' "$*" >&2; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --repo) repo="${2-}"; shift 2 ;;
    --branch) branch="${2-}"; shift 2 ;;
    --base) base="${2-}"; shift 2 ;;
    --remote) remote="${2-}"; shift 2 ;;
    --backup-branch) backup="${2-}"; shift 2 ;;
    --refspec) refspec="${2-}"; shift 2 ;;
    --state-dir) state_dir="${2-}"; shift 2 ;;
    --repo-name) repo_name="${2-}"; shift 2 ;;
    --lifeos-write) lifeos_write="${2-}"; shift 2 ;;
    --guard) guard="${2-}"; shift 2 ;;
    --gitleaks) gl="${2-}"; shift 2 ;;
    --gl-config) gl_config="${2-}"; shift 2 ;;
    --gl-ignore) gl_ignore="${2-}"; shift 2 ;;
    --isa-key-file) isa_key_file="${2-}"; shift 2 ;;
    --ctl-timeout) ctl_timeout="${2-}"; shift 2 ;;
    *) usage; exit 2 ;;
  esac
done

# --- Validation des entrées -------------------------------------------------------------------
valid_branch() {
  [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]{0,99}$ ]] || return 1
  case "${1,,}" in
    main|master|head|refs/*|*..*|*/|*.lock) return 1 ;;
  esac
  return 0
}

if [ -z "$repo" ] || [ ! -d "$repo/.git" ]; then err "dépôt absent : $repo"; exit 1; fi
if [ -z "$branch" ] || ! valid_branch "$branch"; then err "branche de travail invalide"; exit 1; fi
if [ -z "$backup" ] || ! valid_branch "$backup"; then err "branche de secours invalide"; exit 1; fi
[ "$backup" != "$branch" ] || { err "branche de secours identique à la branche de travail"; exit 1; }
[[ "$base" =~ ^[0-9a-f]{40}$ ]] || { err "SHA de départ invalide"; exit 1; }
[ -n "$remote" ] || { err "distant vide"; exit 1; }
case "$remote" in
  *://*@*) err "distant avec identifiants dans l'URL : refusé (le jeton passe par l'environnement)"; exit 1 ;;
esac
[ -n "$refspec" ] || refspec="HEAD:refs/heads/$branch"
case "$refspec" in
  "HEAD:refs/heads/"*) ;;
  *) err "refspec attendu HEAD:refs/heads/<branche>"; exit 1 ;;
esac
dest="${refspec#HEAD:refs/heads/}"
valid_branch "$dest" || { err "destination de push invalide"; exit 1; }
[ "$dest" = "$branch" ] || { err "destination de push hors de la branche travaillée"; exit 1; }
[ -n "$repo_name" ] || repo_name=$(basename -- "$(cd "$repo" && pwd -P)")
case "$lifeos_write" in true|false) ;; *) err "lifeos-write attendu true ou false"; exit 1 ;; esac
[[ "$ctl_timeout" =~ ^[0-9]{1,4}$ && "$ctl_timeout" -ge 1 ]] || ctl_timeout=180

work=$(mktemp -d "${TMPDIR:-/tmp}/push-branch.XXXXXX") || { err "dossier de travail impossible"; exit 1; }
trap 'rm -rf "$work"' EXIT

# --- git local (hooks et fsmonitor neutralisés) ------------------------------------------------
gitq() {
  git -C "$repo" -c core.hooksPath=/dev/null -c core.fsmonitor=false \
      -c commit.gpgsign=false -c gc.auto=0 "$@"
}

# --- git réseau : environnement vidé, seules les variables d'authentification de l'appelant
#     (GIT_CONFIG_*) sont transmises ; ni config locale du dépôt, ni jeton en argument/URL.
net_git() {
  local -a e=( "PATH=$PATH" "HOME=${HOME:-/tmp}" "GIT_CONFIG_GLOBAL=/dev/null"
               "GIT_CONFIG_NOSYSTEM=1" "GIT_TERMINAL_PROMPT=0" "GIT_ASKPASS=/bin/false" )
  local i n="${GIT_CONFIG_COUNT:-0}" k v
  if [[ "$n" =~ ^[0-9]{1,3}$ ]]; then
    e+=("GIT_CONFIG_COUNT=$n")
    for (( i = 0; i < n; i++ )); do
      k="GIT_CONFIG_KEY_$i"; v="GIT_CONFIG_VALUE_$i"
      [ -n "${!k+x}" ] && e+=("$k=${!k}")
      [ -n "${!v+x}" ] && e+=("$v=${!v}")
    done
  fi
  env -i "${e[@]}" git "$@"
}

# --- Contrôles communs au push normal et au secours -------------------------------------------
range_checks() { # $1 = SHA final ; $2 = branche de destination (garde de destination)
  local h="$1" d="$2" key
  gitq merge-base --is-ancestor "$base" "$h" \
    || { err "historique réécrit depuis le SHA de départ : rien n'est poussé"; return 1; }
  if [ -n "$guard" ]; then
    [ -x "$guard" ] || { err "garde de destination introuvable : rien n'est poussé"; return 1; }
    bash "$guard" destination "$lifeos_write" "LordThiouk/$repo_name" "$d" \
      || { err "garde de destination : $d refusée"; return 1; }
  fi
  [ -n "$gl" ] || { err "gitleaks absent : rien n'est poussé"; return 1; }
  local -a cfg=() ign=()
  [ -n "$gl_config" ] && [ -s "$gl_config" ] && cfg=(--config "$gl_config")
  [ -n "$gl_ignore" ] && [ -d "$gl_ignore" ] && ign=(--gitleaks-ignore-path "$gl_ignore")
  timeout -k 5 "$ctl_timeout" "$gl" detect --source "$repo" --log-opts="$base..$h" \
    --no-banner --redact "${cfg[@]}" "${ign[@]}" >/dev/null 2>&1 \
    || { err "gitleaks a refusé la plage contrôlée (secret probable ou contrôle impossible) : rien n'est poussé"; return 1; }
  if [ -n "$isa_key_file" ] && [ -r "$isa_key_file" ] && [ -s "$isa_key_file" ]; then
    key=$(tr -d ' \t\r\n' < "$isa_key_file")
    if [ "${#key}" -ge 32 ]; then
      gitq log -p --binary --no-ext-diff --no-textconv --format= "$base..$h" > "$work/run.diff" 2>/dev/null \
        || { rm -f "$work/run.diff"; err "contrôle de clé ISA incomplet : rien n'est poussé"; return 1; }
      if grep -qiF -- "$key" "$work/run.diff" 2>/dev/null; then
        rm -f "$work/run.diff"
        err "la clé ISA apparaît dans les commits : rien n'est poussé"
        return 1
      fi
      rm -f "$work/run.diff"
    fi
  fi
  return 0
}

# --- Push depuis une copie nue : aucune config ni hook du dépôt de l'agent --------------------
push_refspec() { # $1 = refspec
  local b="$work/repo.git" h
  h=$(gitq rev-parse HEAD) || return 1
  rm -rf "$b"
  git init -q --bare "$b" || return 1
  net_git -C "$b" -c protocol.file.allow=always fetch -q --no-tags "file://$repo_abs" \
    "+refs/heads/$branch:refs/heads/$branch" || return 1
  [ "$(git -C "$b" rev-parse -q --verify "refs/heads/$branch")" = "$h" ] || return 1
  git -C "$b" symbolic-ref HEAD "refs/heads/$branch" || return 1
  net_git -C "$b" push --no-verify --porcelain "$remote" "$1"
}

# --- Preuve d'origine : les commits présents seulement à distance sont-ils tous connus du
#     démon de sauvegarde (SHA qu'il a poussés, notés dans son état) ? Jamais un message.
#     Décidée avant tout rebase : l'arbre de l'agent fait foi dès que l'origine est prouvée.
from_run() { # $1 = référence distante
  local f c
  local -a rec=()
  [ -n "$state_dir" ] && [ -d "$state_dir" ] || return 1
  for f in "$state_dir/pushed" "$state_dir/pushed.log"; do
    [ -r "$f" ] || continue
    while IFS= read -r c; do
      c=$(printf '%s' "$c" | tr -dc '0-9a-fA-F' | tr 'A-F' 'a-f')
      [[ "$c" =~ ^[0-9a-f]{40}$ ]] || continue
      gitq cat-file -e "$c^{commit}" 2>/dev/null && rec+=("^$c")
    done < "$f"
  done
  [ "${#rec[@]}" -gt 0 ] || return 1
  c=$(gitq rev-list "$1" "^HEAD" "${rec[@]}" 2>/dev/null) || return 1
  [ -z "$c" ]
}

# --- Branche de secours : mêmes contrôles, puis push, puis échec nommé -------------------------
backup_push() {
  local h
  h=$(gitq rev-parse HEAD) || { err "HEAD illisible"; return 12; }
  log "conflit avec des commits étrangers sur $branch : rien n'est écrasé"
  if ! range_checks "$h" "$backup"; then
    err "contrôle en échec : la branche de secours $backup n'est pas poussée non plus"
    return 11
  fi
  if ! push_refspec "HEAD:refs/heads/$backup"; then
    err "push de secours refusé sur $backup (branche existante ou droit insuffisant)"
    return 12
  fi
  log "commits de l'agent poussés sur la branche de secours $backup (${h:0:7})"
  return 10
}

# --- Principal -------------------------------------------------------------------------------
repo_abs=$(cd "$repo" && pwd -P) || { err "dépôt illisible"; exit 1; }
[ "$(gitq symbolic-ref -q --short HEAD 2>/dev/null || true)" = "$branch" ] \
  || { err "branche courante différente de $branch : rien n'est poussé"; exit 1; }
gitq rev-parse -q --verify HEAD >/dev/null || { err "HEAD introuvable"; exit 1; }

remote_sha=$(net_git ls-remote --heads "$remote" "refs/heads/$branch" 2>/dev/null | awk 'NR==1{print $1}')
if [ -n "$remote_sha" ]; then
  net_git -C "$repo" fetch -q --no-tags "$remote" "+refs/heads/$branch:refs/push-branch/remote" \
    || { err "fetch de $branch impossible : rien n'est poussé"; exit 1; }
  gitq rev-parse -q --verify refs/push-branch/remote >/dev/null \
    || { err "référence distante illisible : rien n'est poussé"; exit 1; }
  if gitq merge-base --is-ancestor refs/push-branch/remote HEAD; then
    log "distant déjà contenu dans HEAD : avance rapide"
  elif from_run refs/push-branch/remote; then
    agent_head=$(gitq rev-parse HEAD) || { err "HEAD illisible"; exit 1; }
    agent_tree=$(gitq rev-parse 'HEAD^{tree}') || { err "arbre de HEAD illisible"; exit 1; }
    if gitq -c user.name="Papa Diop" \
            -c user.email="76528706+LordThiouk@users.noreply.github.com" \
            merge -s ours --no-edit \
            -m "merge: conserve l'arbre de l'agent (sauvegardes du run)" \
            refs/push-branch/remote >/dev/null 2>&1; then
      merged_tree=$(gitq rev-parse 'HEAD^{tree}' 2>/dev/null || true)
      if [ "$merged_tree" != "$agent_tree" ]; then
        gitq reset --hard "$agent_head" >/dev/null 2>&1 || true
        err "l'arbre de l'agent n'est pas conservé après la fusion : rien n'est poussé"
        exit 1
      fi
      log "distant composé uniquement des sauvegardes du run : pas de rebase, arbre de l'agent conservé, historique distant gardé"
    else
      gitq merge --abort >/dev/null 2>&1 || true
      log "fusion de conservation impossible : passage par la branche de secours"
      backup_push
      exit $?
    fi
  elif gitq rebase refs/push-branch/remote >/dev/null 2>&1; then
    log "rebase sur le distant réussi"
  else
    gitq rebase --abort >/dev/null 2>&1 || true
    backup_push
    exit $?
  fi
fi

h=$(gitq rev-parse HEAD) || { err "HEAD illisible"; exit 1; }
range_checks "$h" "$branch" || exit 1
if ! push_refspec "$refspec"; then
  err "push refusé (branche avancée ailleurs ou droit insuffisant), rien n'a été forcé"
  exit 1
fi
log "push OK : $branch (${h:0:7})"
exit 0
