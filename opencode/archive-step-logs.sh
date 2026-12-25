#!/usr/bin/env bash
# Archive privée des étapes d'orchestration (plan, collecte, signature…) quand elles échouent :
# leur détail n'est plus affiché, il ne doit pas mourir avec le runner.
#   CI_TOKEN=... ARCHIVE_REPO=... ARCHIVE_JOB=... RUN_ID=... RUN_ATTEMPT=... \
#     archive-step-logs.sh <racine des outils lifeos-ci>
set +x
set -uo pipefail
root="${1:?}"
logs="${RUNNER_TEMP:?}/private-logs"
if [ ! -d "$logs" ]; then echo "[public] aucun journal privé à archiver"; exit 0; fi
job=$(printf '%s' "${ARCHIVE_JOB:-etape}" | tr -c 'A-Za-z0-9._-' '_' | sed 's/^[^A-Za-z0-9]*//' | cut -c1-64)
w=$(mktemp -d "$RUNNER_TEMP/tools.XXXXXX") || exit 1
trap 'rm -rf "$w"' EXIT
mkdir -p "$w/opencode"
cp "$root"/opencode/{redact-log.sh,internal-logs.sh,log-recipient.txt} "$w/opencode/"

# Mêmes versions épinglées que ci.yml. gitleaks absent : l'archive part chiffrée.
fetch() { # <url> <sha256> <fichier à extraire> <destination>
  curl -sSfL --retry 2 -o "$w/dl.tgz" "$1" 2>/dev/null \
    && echo "$2  $w/dl.tgz" | sha256sum -c --quiet >/dev/null 2>&1 \
    && tar -xzf "$w/dl.tgz" -C "$w" "$3" && install -m 0755 "$w/$3" "$4"
}
fetch "https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz" \
  551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb gitleaks "$w/opencode/gitleaks" || true
if ! command -v age >/dev/null 2>&1; then
  mkdir -p "$w/bin"
  fetch "https://github.com/FiloSottile/age/releases/download/v1.2.1/age-v1.2.1-linux-amd64.tar.gz" \
    7df45a6cc87d4da11cc03a539a7470c15b1041ab2b396af088fe9990f7c79d50 age/age "$w/bin/age" || true
  PATH="$w/bin:$PATH"
fi

private=$(GH_TOKEN="${CI_TOKEN:-}" bash "$root/opencode/repo-private.sh" "${ARCHIVE_REPO:?}")
if out=$(printf '%s\n' "${CI_TOKEN:-}" | bash "$root/opencode/archive-private.sh" \
     --repo "$ARCHIVE_REPO" --job "${job:-etape}" --run "${RUN_ID:?}" --attempt "${RUN_ATTEMPT:-1}" \
     --tools "$w" --private "$private" --source "etapes=$logs" 2>/dev/null); then
  echo "[public] $out"
else
  echo "::error::archive privée impossible"
  exit 1
fi
