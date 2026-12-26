#!/usr/bin/env bash
# Signe l'étape 6 (max) ou 7 (close) d'une ISA, seulement si tout ce qui la justifie est prouvé.
# Aucun modèle, aucun réseau : le workflow fournit les verdicts, l'archive et le run.
#
#   opencode/sign-max-close.sh --step 6 --repo-dir D --repo NOM --branch B --isa CHEMIN \
#       --lifeos DIR --run-json F --default-branch main --verdicts DIR --archives DIR
#   opencode/sign-max-close.sh --step 7 --repo-dir D --repo NOM --branch B --isa CHEMIN --lifeos DIR
#
#   --verdicts : un sous-dossier par branche max/<isa>/*, contenu de la branche
#   --archives : un sous-dossier par archive du run, avec MANIFESTE.txt (clair) ou RUN.txt (chiffré)
#
# Étape 6, tout est exigé :
#   - ISA à l'empreinte valide, aucune case ouverte dans le périmètre, étapes 1 à 5 signées ;
#   - chaque feature de l'ISA couverte par un PASS de Max : même ISA, contenu identique (hash),
#     commit de la branche, aucun code changé depuis ; aucun refus de Max sur ce même contenu ;
#   - un seul Max global, dans un run réussi de la branche par défaut, PASS sur le commit exact.
# Étape 7 : étapes 1 à 6 signées pour l'état actuel, aucune case ouverte, complétude LifeOS.
#
# Le script n'écrit que le fichier de signatures, par FullRunSignBuild.ts (LifeOS). La clé est lue
# par LifeOS sous $HOME. Il ne change ni l'ISA ni sa phase, ne committe et ne pousse rien.
# Code 0 = signé ou déjà signé, 1 = refus (rien n'est modifié), 2 = usage.
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
refuse() { printf '%s: REFUS — %s\n' "$PROG" "$*" >&2; exit 1; }

step="" dir="" repo="" branch="" isa="" lifeos="" run_json="" default_branch="" verdicts="" archives=""
while [ "$#" -gt 0 ]; do
  [ "$#" -ge 2 ] || die "valeur manquante : $1"
  case "$1" in
    --step) step=$2 ;;
    --repo-dir) dir=$2 ;;
    --repo) repo=$2 ;;
    --branch) branch=$2 ;;
    --isa) isa=$2 ;;
    --lifeos) lifeos=$2 ;;
    --run-json) run_json=$2 ;;
    --default-branch) default_branch=$2 ;;
    --verdicts) verdicts=$2 ;;
    --archives) archives=$2 ;;
    *) die "option inconnue : $1" ;;
  esac
  shift 2
done
case "$step" in 6|7) ;; *) die "--step 6 ou 7" ;; esac
if [ -z "$repo" ] || [ -z "$branch" ] || [ -z "$isa" ]; then die "--repo, --branch et --isa requis"; fi
[ -d "$dir/.git" ] || die "--repo-dir : dépôt git requis"
dir=$(cd "$dir" && pwd -P)
case "/$isa/" in *"/../"*|//*) die "--isa : chemin relatif au dépôt" ;; esac
[ -f "$dir/$isa" ] || die "ISA introuvable"
export LIFEOS_TOOLS="$lifeos/LIFEOS/TOOLS"
for f in FullRunSignBuild.ts ISATool.ts; do
  [ -f "$LIFEOS_TOOLS/$f" ] || die "LifeOS sans $f : version incompatible"
done
if [ "$step" = 6 ]; then
  [ -f "$run_json" ] || die "--run-json requis"
  [ -n "$default_branch" ] || die "--default-branch requis"
  if [ ! -d "$verdicts" ] || [ ! -d "$archives" ]; then die "--verdicts et --archives requis"; fi
fi

ISA="$dir/$isa"
CARRY="$(dirname "$isa")/fullrun-carry.json"
[ -z "$(git -C "$dir" status --porcelain)" ] || refuse "copie de travail modifiée"
head=$(git -C "$dir" rev-parse HEAD)
# LifeOS ne contrôle une case cochée par un humain qu'avec la clé dans l'environnement : sans elle,
# toute ISA qui en contient serait refusée. Même clé que sous $HOME, donnée au seul LifeOS.
lifeos_bun() {
  ISA_STAMP_KEY=$(cat "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" 2>/dev/null || true) bun "$@"
}
# </dev/null : appelé dans des boucles qui lisent leur entrée standard.
proof() { lifeos_bun "$HERE/sign-max-close.mjs" "$1" --isa "$ISA" "${@:2}" </dev/null; }

bun "$LIFEOS_TOOLS/ISATool.ts" verify "$ISA" >&2 || refuse "empreinte de l'ISA invalide"

# Toutes les features de l'ISA, sans regroupement : rien ne doit manquer à la couverture.
mapfile -t features < <(bash "$HERE/max-global-preflight-gate.sh" features --isa "$ISA")
[ "${#features[@]}" -gt 0 ] || refuse "aucune feature dans l'ISA"
union=$(IFS=+; printf '%s' "${features[*]}")
bash "$HERE/max-global-preflight-gate.sh" check --isa "$ISA" --preflight-feature "$union" >&2 \
  || refuse "cases ouvertes ou features non couvertes"

if proof signed --step "$step" 2>/dev/null \
   && { [ "$step" = 7 ] || proof prove --target 7 2>/dev/null; }; then
  echo "étape $step déjà signée pour cet état"
  exit 0
fi

check_features() {
  local f spec hash sha got feat
  local -A covered=()
  while IFS= read -r -d '' f; do
    # Une branche max/<nom de fichier>/* peut servir à plusieurs ISA : seul le chemin exact compte.
    jq -e --arg p "/$isa" '.role == "max" and ((.isa // "") | endswith($p))' "$f" >/dev/null 2>&1 || continue
    spec=$(jq -r '.feature // ""' "$f")
    [[ "$spec" =~ ^F[0-9]+(\.[0-9]+)?(\+F[0-9]+(\.[0-9]+)?)*$ ]] || continue
    hash=$(bash "$HERE/isa-features.sh" hash "$ISA" --feature "$spec" --repo "$dir" </dev/null) \
      || refuse "$spec : contenu illisible"
    [ "$(jq -r '.files_hash // ""' "$f")" = "$hash" ] || { echo "$spec : verdict d'un autre contenu, ignoré" >&2; continue; }
    got=$(jq -r '.verdict // ""' "$f")
    [ "$got" = PASS ] || refuse "$spec : Max a refusé ce contenu"
    sha=$(jq -r '.sha // ""' "$f")
    proof fresh --sha "$sha" || { echo "$spec : PASS périmé, ignoré" >&2; continue; }
    for feat in ${spec//+/ }; do covered[$feat]=1; done
  done < <(find "$verdicts" -type f -name '*.json' -print0 | sort -z)
  local missing=()
  for feat in "${features[@]}"; do [ -n "${covered[$feat]:-}" ] || missing+=("$feat"); done
  [ "${#missing[@]}" -eq 0 ] || refuse "sans PASS de Max à jour : ${missing[*]}"
}

# En-tête seulement (jusqu'à la première ligne vide), première valeur du champ.
meta() { sed '/^$/q' "$1" | sed -n "s/^$2=//p" | head -n 1; }

check_global() {
  jq -e --arg b "$default_branch" \
    '.status == "completed" and .conclusion == "success" and .head_branch == $b' "$run_json" >/dev/null \
    || refuse "run de Max global non réussi, ou hors de la branche par défaut"
  local title found=0 d m
  title="$(jq -r '.display_title // ""' "$run_json") "
  case "$title" in *"→ $repo@$branch "*) ;; *) refuse "ce run ne porte pas sur ce dépôt et cette branche" ;; esac
  for d in "$archives"/*/; do
    m="${d}MANIFESTE.txt"
    [ -f "$m" ] || m="${d}RUN.txt"
    [ -f "$m" ] || continue
    if [ "$(meta "$m" agent)" != max ] || [ "$(meta "$m" etape)" != 6 ]; then continue; fi
    [ -z "$(meta "$m" feature)" ] || continue
    found=$((found + 1))
    [ "$(meta "$m" run)" = "$(jq -r '.id' "$run_json")" ] || refuse "archive d'un autre run"
    if [ "$(meta "$m" isa)" != "$isa" ] || [ "$(meta "$m" branche)" != "$branch" ]; then
      refuse "Max global d'une autre ISA ou d'une autre branche"
    fi
    if [ "$(meta "$m" statut)" != ok ] || [ "$(meta "$m" verdict | tr '[:upper:]' '[:lower:]')" != pass ]; then
      refuse "Max global sans PASS"
    fi
    [ "$(meta "$m" sha)" = "$head" ] || refuse "Max global porte sur un autre commit que la branche"
  done
  [ "$found" -eq 1 ] || refuse "un seul verdict de Max global attendu, $found trouvé(s)"
}

if [ "$step" = 6 ]; then
  proof prove --target 6 --feature "$union" || refuse "étapes 1 à 5 non prouvées"
  check_features
  check_global
else
  proof signed --step 6 || refuse "étape 6 non signée pour cet état"
  proof prove --target 7 || refuse "étapes 1 à 6 non prouvées"
  proof close || refuse "complétude"
fi

undo() { git -C "$dir" checkout -q -- "$CARRY"; }
lifeos_bun "$LIFEOS_TOOLS/FullRunSignBuild.ts" --isa "$ISA" --step "$step" >&2 || { undo; refuse "signature impossible"; }
# Relecture : la signature écrite ouvre bien la suite, et rien d'autre n'a bougé.
proof signed --step "$step" || { undo; refuse "signature non relue"; }
proof prove --target 7 || { undo; refuse "la signature n'ouvre pas la clôture"; }
[ "$(git -C "$dir" status --porcelain)" = " M $CARRY" ] || { undo; refuse "un autre fichier a changé"; }
echo "étape $step signée"
