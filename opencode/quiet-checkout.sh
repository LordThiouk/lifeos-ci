#!/usr/bin/env bash
# Clone complet d'une cible sans rien afficher : actions/checkout liste toutes les branches
# du dépôt dans le journal, public ici. Historique et branches complets, branche locale
# suivie, aucun identifiant laissé dans le clone.
#   CI_TOKEN=... quiet-checkout.sh <dépôt> <branche> <dossier>
set +x
set -euo pipefail
repo="${1:?}" branch="${2:?}" dest="${3:?}"
[[ "$repo" =~ ^[A-Za-z0-9._-]+$ && "$repo" != *..* ]] || { echo "::error::dépôt invalide"; exit 2; }
[[ "$branch" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*$ && "$branch" != *..* ]] || { echo "::error::branche invalide"; exit 2; }
auth=$(printf 'x-access-token:%s' "${CI_TOKEN:?}" | base64 -w0)
# En-tête dans l'environnement du seul git : ni argument, ni URL, ni .git/config.
rm -rf "$dest"
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 GIT_CONFIG_COUNT=2 \
GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/dev/null \
GIT_CONFIG_KEY_1=http.https://github.com/.extraheader GIT_CONFIG_VALUE_1="AUTHORIZATION: basic $auth" \
  git clone -q --branch "$branch" "https://github.com/LordThiouk/$repo.git" "$dest" \
  >/dev/null 2>&1 || { echo "::error::clone de la cible impossible"; exit 1; }
if git -C "$dest" config --get-all http.https://github.com/.extraheader >/dev/null; then
  echo "::error::identifiant présent dans le clone"
  exit 1
fi
