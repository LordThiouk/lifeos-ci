#!/usr/bin/env bash
# Tests dashboard ISA pipeline (lot P1) — render + upsert idempotent (mock gh).
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

D="$root/isa-pipeline-dashboard.sh"
C="$root/pr-review-comment.sh"
[ -x "$D" ] || chmod +x "$D" "$C" "$root/human-tick-pr.sh" "$root/isa-features.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

ISA="$tmp/ISA.md"
cat > "$ISA" <<'EOF'
## Features

### F1 · Alpha

- [x] ISC-A1: a1 [app: x]
- [x] ISC-A2: a2 [app: x]
- [ ] ISC-A3: a3 [app: x]

### F2 · Beta

- [ ] ISC-B1: b1 [app: x]
- [ ] ISC-B2: b2 [app: x]
- [ ] ISC-B3: Papa. [scope:human — tick démo]
EOF

STATE="$tmp/state.json"
cat > "$STATE" <<'EOF'
{
  "head_sha": "abc1234",
  "phase": "verify-parallel",
  "next_step": "verify-parallel",
  "reason": "features sans verify 3/3",
  "vera": {"status": "PASS", "sha": "abc1234"},
  "serena": {"status": "PASS", "sha": "abc1234"},
  "max_global": "PENDING",
  "features": {
    "F1": {
      "build": "PASS",
      "code_review": "PASS",
      "silas": "BLOCK",
      "forge": "PENDING",
      "max": "PENDING",
      "retries": 0,
      "links": {
        "build": "https://example.test/build-f1",
        "code_review": "https://example.test/cr-f1",
        "silas": "https://example.test/silas-f1"
      }
    },
    "F2": {
      "build": "PASS",
      "code_review": "PENDING",
      "silas": "PENDING",
      "forge": "PENDING",
      "max": "PENDING",
      "retries": 0
    }
  }
}
EOF

# --- render ---
body=$("$D" render --isa "$ISA" --state "$STATE" --repo LordThiouk/antenly --pr 97 \
  --branch feature/p1-demo --head-sha abc1234 --next-step verify-parallel \
  --max-parallel 2 --run-url https://example.test/run/1)
printf '%s' "$body" | grep -Fq '<!-- isa-pipeline-dashboard:v1:ISA -->' \
  || ko "marqueur dashboard absent"
printf '%s' "$body" | grep -q 'Prochaine action Papa' || ko "prochaine action absente"
printf '%s' "$body" | grep -q 'verify-parallel' || ko "next_step absent du corps"
printf '%s' "$body" | grep -q '| Feature | Build | CR | Silas | Forge | Max |' \
  || ko "table features absente"
printf '%s' "$body" | grep -q 'https://example.test/build-f1' || ko "lien build absent"
printf '%s' "$body" | grep -q 'ISC-B3' || ko "case human absente"
printf '%s' "$body" | grep -q 'wake_pipeline: true' || ko "wake_pipeline=true absent du lien/inputs"
printf '%s' "$body" | grep -q 'target_repo: antenly' || ko "target_repo doit être le nom court antenly"
if printf '%s' "$body" | grep -q 'target_repo: LordThiouk/antenly'; then
  ko "target_repo ne doit pas être OWNER/NAME"
fi
printf '%s' "$body" | grep -q 'isa-human-tick' || ko "lien isa-human-tick absent"
printf '%s' "$body" | grep -qi "n'absorbe pas les revues" \
  || ko "mention non-absorption absente"
# Ne doit PAS coller une revue complète type « Points bloquants »
if printf '%s' "$body" | grep -q '### Points bloquants'; then
  ko "ne doit pas absorber les revues"
fi
ok "render : marqueur, table, human, wake_pipeline=true, liens seuls"

# --- mock gh pour upsert idempotent ---
: > "$tmp/gh.log"
cat > "$tmp/mock-gh" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
log=${PR_REVIEW_GH_LOG:?}
printf '%s\n' "$*" >> "$log"
args=("$@")
method=GET
path=""
body_from_stdin=0
i=0
while [ "$i" -lt "${#args[@]}" ]; do
  case "${args[$i]}" in
    -X) method=${args[$((i + 1))]-}; i=$((i + 2)); continue ;;
    --jq) i=$((i + 2)); continue ;;
    -F)
      val=${args[$((i + 1))]-}
      case "$val" in
        body=@-) body_from_stdin=1 ;;
        body=@*)
          f=${val#body=@}
          [ -f "$f" ] && cat "$f" > "${PR_REVIEW_LAST_BODY:?}"
          ;;
      esac
      i=$((i + 2)); continue
      ;;
    repos/*) path=${args[$i]}; i=$((i + 1)); continue ;;
    *) i=$((i + 1)); continue ;;
  esac
done
if [ "$body_from_stdin" -eq 1 ]; then
  cat > "${PR_REVIEW_LAST_BODY:?}"
fi

store=${PR_REVIEW_STORE:?}
mkdir -p "$store"

case "$method:$path" in
  GET:repos/*/issues/*/comments*)
    if [ -f "$store/comments.json" ]; then
      cat "$store/comments.json"
    else
      printf '[]\n'
    fi
    ;;
  POST:repos/*/issues/*/comments)
    id=$(cat "$store/next_id" 2>/dev/null || echo 100)
    echo $((id + 1)) > "$store/next_id"
    body=$(cat "${PR_REVIEW_LAST_BODY}")
    url="https://example.test/c/${id}"
    if [ -f "$store/comments.json" ]; then
      jq -c --argjson id "$id" --arg body "$body" --arg url "$url" \
        '. + [{id:$id, body:$body, html_url:$url}]' \
        "$store/comments.json" > "$store/comments.json.new"
    else
      jq -nc --argjson id "$id" --arg body "$body" --arg url "$url" \
        '[{id:$id, body:$body, html_url:$url}]' \
        > "$store/comments.json.new"
    fi
    mv "$store/comments.json.new" "$store/comments.json"
    jq -nc --argjson id "$id" --arg url "$url" \
      '{id:$id, html_url:$url, action:"created"}'
    ;;
  PATCH:repos/*/issues/comments/*)
    cid=${path##*/}
    body=$(cat "${PR_REVIEW_LAST_BODY}")
    url="https://example.test/c/${cid}"
    jq -c --argjson id "$cid" --arg body "$body" \
      'map(if .id == $id then .body=$body else . end)' \
      "$store/comments.json" > "$store/comments.json.new"
    mv "$store/comments.json.new" "$store/comments.json"
    jq -nc --argjson id "$cid" --arg url "$url" \
      '{id:$id, html_url:$url, action:"updated"}'
    ;;
  *)
    echo "mock-gh: unhandled $method $path" >&2
    exit 2
    ;;
esac
MOCK
chmod +x "$tmp/mock-gh"

export PR_REVIEW_GH="$tmp/mock-gh"
export PR_REVIEW_GH_LOG="$tmp/gh.log"
export PR_REVIEW_STORE="$tmp/store"
export PR_REVIEW_LAST_BODY="$tmp/last_body"
mkdir -p "$PR_REVIEW_STORE"
echo 100 > "$PR_REVIEW_STORE/next_id"

MARKER='<!-- isa-pipeline-dashboard:v1:ISA -->'

# 1er upsert → created
out1=$("$D" upsert --isa "$ISA" --state "$STATE" --repo LordThiouk/antenly --pr 97 \
  --branch feature/p1-demo --next-step verify-parallel --max-parallel 2)
printf '%s' "$out1" | grep -q '"action":"created"' || ko "1er upsert devrait created : $out1"
count=$(jq 'length' "$PR_REVIEW_STORE/comments.json")
[ "$count" = 1 ] || ko "attendu 1 commentaire après create, got $count"
ok "upsert #1 → created (1 commentaire)"

# 2e upsert (même marqueur, corps mis à jour) → updated, toujours 1
STATE2="$tmp/state2.json"
jq '.next_step="max-parallel" | .phase="max-parallel" | .features.F1.silas="PASS" | .features.F1.forge="PASS"' \
  "$STATE" > "$STATE2"
out2=$("$D" upsert --isa "$ISA" --state "$STATE2" --repo LordThiouk/antenly --pr 97 \
  --branch feature/p1-demo --next-step max-parallel --max-parallel 2)
printf '%s' "$out2" | grep -q '"action":"updated"' || ko "2e upsert devrait updated : $out2"
count=$(jq 'length' "$PR_REVIEW_STORE/comments.json")
[ "$count" = 1 ] || ko "idempotent : toujours 1 commentaire, got $count"
body_stored=$(jq -r '.[0].body' "$PR_REVIEW_STORE/comments.json")
printf '%s' "$body_stored" | grep -Fq "$MARKER" || ko "marqueur perdu après update"
printf '%s' "$body_stored" | grep -q 'max-parallel' || ko "corps non mis à jour"
ok "upsert #2 → updated (toujours 1 commentaire, corps rafraîchi)"

# dry-run → updated (commentaire existe)
printf '%s\nbody\n' "$MARKER" > "$tmp/dry-body.md"
dry=$("$C" upsert-dashboard --repo LordThiouk/antenly --pr 97 --marker "$MARKER" \
  --body-file "$tmp/dry-body.md" --dry-run)
printf '%s' "$dry" | grep -q 'action=updated' || ko "dry-run devrait updated : $dry"
printf '%s' "$dry" | grep -q 'dry_run=true' || ko "dry_run flag absent"
ok "dry-run upsert idempotent (updated)"

# dry-run create path
OTHER='<!-- isa-pipeline-dashboard:v1:OTHER -->'
printf '%s\nother\n' "$OTHER" > "$tmp/dry-other.md"
dry2=$("$C" upsert-dashboard --repo LordThiouk/antenly --pr 97 \
  --marker "$OTHER" --body-file "$tmp/dry-other.md" --dry-run)
printf '%s' "$dry2" | grep -q 'action=created' || ko "dry-run OTHER devrait created : $dry2"
ok "dry-run create si marqueur absent"

# Refuse extra_repos
printf '%s\n' "$MARKER" > "$tmp/dry-extra.md"
set +e
"$C" upsert-dashboard --repo 'a/b,c/d' --pr 1 --marker "$MARKER" \
  --body-file "$tmp/dry-extra.md" --dry-run >/dev/null 2>&1
rc=$?
set -e
[ "$rc" -eq 2 ] || ko "extra_repos devrait exit 2, got $rc"
ok "extra_repos refusé"

echo "ALL DASHBOARD UPSERT OK"
