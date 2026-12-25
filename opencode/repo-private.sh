#!/usr/bin/env bash
# Le dépôt cible est-il privé ? Affiche `true` seulement si l'API le confirme ; toute autre
# réponse (public, erreur, réseau) donne `false`, donc des journaux chiffrés.
#   GH_TOKEN=... repo-private.sh <dépôt>
set -uo pipefail
[[ "${1:-}" =~ ^[A-Za-z0-9._-]+$ ]] || { echo false; exit 0; }
r=$(gh api "repos/LordThiouk/$1" --jq .private 2>/dev/null | head -n 1) || r=""
if [ "$r" = true ]; then echo true; else echo false; fi
