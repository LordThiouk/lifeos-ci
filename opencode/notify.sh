#!/usr/bin/env bash
# Webhook de fin de run. Toujours non bloquant (sortie 0), jamais de secret affiché.
# Variables lues : OC_NOTIFY_URL, OC_NOTIFY_KEY, OC_JOB, OC_AGENT, OC_STATUS,
# OC_OPENCODE_STATUS, OC_TARGET_REPO, OC_BRANCH, OC_MODEL, OC_SHA, OC_RUN_URL,
# OC_MESSAGE. OC_STATUS est le statut final du job ; OC_OPENCODE_STATUS le statut
# propre à opencode (champ distinct).
# Le code HTTP est toujours affiché ; hors 2xx : ::warning:: + extrait du corps (300 car., masqué).
set -euo pipefail

# Corps de réponse (diagnostic hors 2xx) : 1 ligne, masqué, borné. Jamais le brut :
# jetons/clés connus, Bearer, URL, e-mail et IPv4 sont remplacés avant l'affichage.
# La clé et l'URL de notification sont lues depuis l'environnement (jamais en argument).
notify_body_excerpt() { # <fichier> -> stdout (1 ligne, 300 caractères max)
  local f="$1"
  [ -s "$f" ] || return 0
  command -v perl >/dev/null 2>&1 || { echo "(corps non affiché : perl absent)"; return 0; }
  head -c 4000 "$f" 2>/dev/null | NB_KEY="${OC_NOTIFY_KEY:-}" NB_URL="${OC_NOTIFY_URL:-}" perl -0777 -ne '
    my $k = $ENV{NB_KEY} // ""; my $u = $ENV{NB_URL} // "";
    $_ =~ s/[^\x09\x0A\x0D\x20-\x7E\x{80}-\x{10FFFF}]//g;
    $_ =~ s/\Q$k\E/[REDACTED]/g if length($k) >= 4;
    $_ =~ s/\Q$u\E/[REDACTED:url]/g if length($u) >= 8;
    s/-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----.*?(?:-----END [A-Z0-9 ]*PRIVATE KEY-----|\z)/[REDACTED:private-key]/gs;
    s/\bgithub_pat_[A-Za-z0-9_]{10,}/[REDACTED:token]/g;
    s/\bgh[pousr]_[A-Za-z0-9]{10,}/[REDACTED:token]/g;
    s/\bhf_[A-Za-z0-9]{10,}/[REDACTED:token]/g;
    s/\bsk-[A-Za-z0-9_-]{10,}/[REDACTED:token]/g;
    s/\bxox[abposr]-[A-Za-z0-9-]{8,}/[REDACTED:token]/g;
    s/\b(?:AKIA|ASIA)[0-9A-Z]{16}\b/[REDACTED:token]/g;
    s/\beyJ[A-Za-z0-9_-]{6,}\.[A-Za-z0-9_-]{6,}\.[A-Za-z0-9_-]{6,}/[REDACTED:jwt]/g;
    s/\b(bearer|basic|token)\s+[A-Za-z0-9._~+\/=-]{6,}/$1 [REDACTED]/gi;
    s/(x-access-token:)[^\s@"\x27]+/$1\[REDACTED\]/gi;
    s/((?:api[_-]?key|apikey|secret|password|passwd|token|authorization|key)["\x27]?\s*[:=]\s*["\x27]?)[^\s"\x27,;&}]{4,}/$1\[REDACTED\]/gi;
    s/[a-z][a-z0-9+.-]*:\/\/[^\s"\x27<>]+/[REDACTED:url]/gi;
    s/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/[REDACTED:email]/g;
    s/\b(?:\d{1,3}\.){3}\d{1,3}\b/[REDACTED:ip]/g;
    s/(?<![0-9A-Fa-f])[0-9A-Fa-f]{32,}(?![0-9A-Fa-f])/[REDACTED:hex]/g;
    s/\s+/ /g; s/^ //; s/ $//;
    print substr($_, 0, 300);
  ' 2>/dev/null || true
}

notify_main() {
  local url="${OC_NOTIFY_URL:-}" key="${OC_NOTIFY_KEY:-}" payload message
  local job="${OC_JOB:-}" agent="${OC_AGENT:-}" status="${OC_STATUS:-}" target="${OC_TARGET_REPO:-}"
  local opencode_status="${OC_OPENCODE_STATUS:-}"
  local branch="${OC_BRANCH:-}" model="${OC_MODEL:-}" sha="${OC_SHA:-}" run_url="${OC_RUN_URL:-}"
  local extra="${OC_MESSAGE:-}"
  local tmp code body

  if [ -z "$url" ] || [ -z "$key" ]; then
    echo "notification ignorée : OC_NOTIFY_URL ou OC_NOTIFY_KEY absent"
    return 0
  fi
  if ! command -v jq >/dev/null 2>&1; then
    echo "notification ignorée : jq absent"
    return 0
  fi

  message="${extra:-${job} (${target}@${branch}) : status=${status} opencode=${opencode_status} model=${model} sha=${sha} — ${run_url}}"
  payload=$(jq -cn \
    --arg job "$job" \
    --arg agent "$agent" \
    --arg status "$status" \
    --arg opencode_status "$opencode_status" \
    --arg target_repo "$target" \
    --arg branch "$branch" \
    --arg model "$model" \
    --arg sha "$sha" \
    --arg run_url "$run_url" \
    --arg message "$message" \
    '{job:$job, agent:$agent, status:$status, opencode_status:$opencode_status, target_repo:$target_repo, branch:$branch, model:$model, sha:$sha, run_url:$run_url, message:$message}') || return 0

  tmp=$(mktemp "${TMPDIR:-/tmp}/oc-notify.XXXXXX") || {
    echo "notification ignorée : fichier temporaire impossible"
    return 0
  }

  # -o : le corps n'est jamais affiché tel quel ; hors 2xx seul un extrait masqué l'est (voir notify_body_excerpt).
  # -w : on récupère le code HTTP, y compris 000 en cas de timeout/réseau.
  if ! code=$(curl -sS --max-time 15 -o "$tmp" -w '%{http_code}' -X POST "$url" \
      -H "Authorization: Bearer $key" \
      -H "X-Automation-Key: $key" \
      -H "Content-Type: application/json" \
      -d "$payload"); then
    code="000"
  fi
  [ -n "$code" ] || code="000"

  echo "notify: HTTP $code"
  case "$code" in
    2[0-9][0-9]) ;;
    *)
      echo "::warning::notification échouée (HTTP $code)"
      if [[ "$code" =~ ^[1-5][0-9][0-9]$ ]]; then
        body=$(notify_body_excerpt "$tmp")
        [ -z "$body" ] || echo "notify: corps (300 car. max, masqué) : $body"
      fi
      ;;
  esac

  rm -f "$tmp"
  return 0
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  notify_main || true
  exit 0
fi
