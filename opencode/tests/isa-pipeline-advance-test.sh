#!/usr/bin/env bash
# Tests chaînage isa-pipeline-advance.sh (sans réseau).
#   opencode/tests/isa-pipeline-advance-test.sh
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/lib.sh"

ADV="$root/isa-pipeline-advance.sh"
chmod +x "$ADV"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- should-advance ---
out=$(bash "$ADV" should-advance --status ok --next-step serena) || ko "ok+serena doit avancer"
echo "$out" | grep -q '^yes' || ko "attendu yes : $out"
ok "should-advance ok+serena → yes"

if bash "$ADV" should-advance --status ok --next-step pause-human >/dev/null; then
  ko "pause-human ne doit pas avancer"
fi
ok "should-advance pause-human → no"

if bash "$ADV" should-advance --status timeout --next-step vera >/dev/null; then
  ko "timeout ne doit pas avancer"
fi
ok "should-advance timeout → no"

if bash "$ADV" should-advance --status quota --next-step vera >/dev/null; then
  ko "quota ne doit pas avancer"
fi
ok "should-advance quota → no"

if bash "$ADV" should-advance --status ok --next-step "done" >/dev/null; then
  ko "done ne doit pas avancer"
fi
ok "should-advance done → no"

if bash "$ADV" should-advance --status oom --next-step vera >/dev/null; then
  ko "oom ne doit pas avancer"
fi
ok "should-advance oom → no"

if bash "$ADV" should-advance --status ok --next-step stop-timeout >/dev/null; then
  ko "stop-timeout ne doit pas avancer"
fi
if bash "$ADV" should-advance --status ok --next-step stop-oom >/dev/null; then
  ko "stop-oom ne doit pas avancer"
fi
ok "should-advance stop-timeout/stop-oom → no"

# --- successor carte nominale P3 ---
[ "$(bash "$ADV" successor --step vera)" = serena ] || ko "vera→serena"
[ "$(bash "$ADV" successor --step serena)" = build-parallel ] || ko "serena→build"
[ "$(bash "$ADV" successor --step build-parallel)" = verify-parallel ] || ko "build→verify"
[ "$(bash "$ADV" successor --step verify-parallel)" = max-parallel ] || ko "verify→max"
[ "$(bash "$ADV" successor --step max-parallel)" = max-global ] || ko "max→max-global"
[ "$(bash "$ADV" successor --step max-global)" = close-prep ] || ko "max-global→close-prep"
[ "$(bash "$ADV" successor --step close-prep)" = done ] || ko "close-prep→done"
ok "successor carte vera→…→done"

# --- retry-cap max 2 / feature ---
state="$tmp/state.json"
printf '{"features":{}}\n' > "$state"
bash "$ADV" retry-cap --state "$state" --feature F1 --max 2 >/dev/null || ko "0 retries → continue"
bash "$ADV" retry-cap --state "$state" --feature F1 --max 2 --record >/dev/null || ko "record 1 → continue"
# 2e essai : cur=2 ≥ max → pause
if bash "$ADV" retry-cap --state "$state" --feature F1 --max 2 --record >/dev/null; then
  ko "retries=2 doit pause"
fi
ok "retry-cap max 2 → pause"

# --- dispatch dry + mock gh (un seul appel) ---
cat > "$tmp/gh" <<'EOS'
#!/usr/bin/env bash
echo "MOCK_GH $*" >> "${GH_LOG:?}"
# Refuse -f model
for a in "$@"; do
  case "$a" in
    model=*|-f) ;;
  esac
  if [[ "$a" == model=* ]] || [[ "$a" == -f && "${2-}" == model=* ]]; then
    echo "FORBIDDEN model" >&2
    exit 99
  fi
done
i=0
while [ $i -lt $# ]; do
  i=$((i+1))
  eval "arg=\${$i}"
  if [ "$arg" = "-f" ]; then
    i=$((i+1))
    eval "val=\${$i}"
    case "$val" in
      model=*) echo "FORBIDDEN model arg" >&2; exit 99 ;;
    esac
  fi
done
echo "dispatched"
exit 0
EOS
chmod +x "$tmp/gh"
: > "$tmp/gh.log"
export GH_BIN="$tmp/gh" GH_LOG="$tmp/gh.log"
export ISA_PIPELINE_DISPATCH_SLEEP=0

out=$(bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci \
  --ref cursor/test \
  --target-repo antenly \
  --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md \
  --job-name isa-pipe-t \
  --max-parallel 2 \
  --timeout-minutes 28 \
  --next-step serena \
  --step-status ok \
  --prompt-path prompts:prompts/brick-fullrun.md)
echo "$out" | grep -q dispatched || ko "dispatch mock : $out"
n=$(wc -l < "$tmp/gh.log" | tr -d ' ')
[ "$n" = 1 ] || ko "un seul re-dispatch attendu (vu $n)"
grep -q 'workflow run isa-pipeline.yml' "$tmp/gh.log" || ko "workflow isa-pipeline.yml attendu"
grep -q 'target_repo=antenly' "$tmp/gh.log" || ko "target_repo manquant"
grep -q 'next_step=serena' "$tmp/gh.log" || ko "next_step manquant"
grep -q 'step_status=ok' "$tmp/gh.log" || ko "step_status manquant"
! grep -E 'model=' "$tmp/gh.log" || ko "model interdit dans dispatch"
ok "dispatch : un seul re-dispatch sans model (+ next_step)"

# dry-run n'appelle pas gh
: > "$tmp/gh.log"
out=$(bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref r \
  --target-repo antenly --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j \
  --dry-run)
echo "$out" | grep -q '^DRY' || ko "dry-run attendu : $out"
n=$(wc -l < "$tmp/gh.log" | tr -d ' ')
[ "$n" = 0 ] || ko "dry-run ne doit pas appeler gh"
ok "dispatch --dry-run"

# branche interdite
if bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref r \
  --target-repo antenly --branch main \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j \
  --dry-run >/dev/null 2>&1; then
  ko "main doit être refusé"
fi
ok "dispatch refuse main"

# --- features : propagation + auto-escalate (4 cas) ---

# 1) une feature → dispatch propage exactement ; pas d'auto-max
: > "$tmp/gh.log"
out=$(bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref cursor/test \
  --target-repo demo-repo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name isa-pipe-t \
  --next-step verify-parallel --step-status ok \
  --features F0 --dry-run)
echo "$out" | grep -q 'features=F0' || ko "cas1 dispatch doit propager features=F0 : $out"
if bash "$ADV" may-auto-escalate --to max-parallel --features F0 >/dev/null; then
  ko "cas1 : auto-max interdit pour une seule feature"
fi
if bash "$ADV" may-auto-escalate --to close-prep --features F0 >/dev/null; then
  ko "cas1 : auto close-prep interdit pour une seule feature"
fi
# build→verify reste autorisé (pas une escalade max)
bash "$ADV" may-auto-escalate --to verify-parallel --features F0 >/dev/null \
  || ko "cas1 : chaînage verify doit rester autorisé"
ok "cas1 : une feature propagée, sans auto-max/close-prep"

# 2) plusieurs features → même liste propagée (normalisée triée)
norm=$(bash "$ADV" normalize-features --features "F2,F0,F1")
[ "$norm" = "F0,F1,F2" ] || ko "cas2 normalize attendu F0,F1,F2 (vu $norm)"
out=$(bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref cursor/test \
  --target-repo demo-repo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name isa-pipe-t \
  --next-step verify-parallel --features "F2,F0,F1" --dry-run)
echo "$out" | grep -q 'features=F0,F1,F2' || ko "cas2 dispatch liste propagée : $out"
if bash "$ADV" may-auto-escalate --to max-parallel --features "F0,F1,F2" >/dev/null; then
  ko "cas2 : sous-ensemble sans isa-features → pas d'auto-max"
fi
# couverture totale explicite → auto-max OK
bash "$ADV" may-auto-escalate --to max-parallel \
  --features "F0,F1,F2" --isa-features "F0,F1,F2" >/dev/null \
  || ko "cas2 : couverture ISA entière doit autoriser auto-max"
# groupes F1+F2 expandés (aligné isa-features feature_set) → couverture OK
norm_g=$(bash "$ADV" normalize-features --features "F1+F2")
[ "$norm_g" = "F1,F2" ] || ko "cas2 expand F1+F2 → F1,F2 (vu $norm_g)"
bash "$ADV" may-auto-escalate --to max-parallel \
  --features "F1+F2" --isa-features "F1,F2" >/dev/null \
  || ko "cas2 : F1+F2 doit couvrir isa F1,F2 pour auto-max"
ok "cas2 : plusieurs features propagées à l'identique"

# 3) sans features → comportement historique (auto-max OK, pas de -f features)
out=$(bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref cursor/test \
  --target-repo demo-repo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name isa-pipe-t \
  --next-step max-parallel --dry-run)
echo "$out" | grep -q 'next_step=max-parallel' || ko "cas3 next_step max : $out"
! echo "$out" | grep -q 'features=' || ko "cas3 : features vide ne doit pas passer -f features"
bash "$ADV" may-auto-escalate --to max-parallel --features "" >/dev/null \
  || ko "cas3 : features vide = ISA entière → auto-max"
bash "$ADV" may-auto-escalate --to close-prep >/dev/null \
  || ko "cas3 : sans --features → auto close-prep"
[ "$(bash "$ADV" successor --step verify-parallel)" = max-parallel ] \
  || ko "cas3 : successor verify→max inchangé"
ok "cas3 : sans features comportement inchangé"

# 3b) corpus HF : transmis tel quel si renseigné, absent du dispatch sinon (comportement inchangé)
out=$(bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref r --target-repo demo-repo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j \
  --next-step verify-parallel --hf-corpus lists/corpus.txt --corpus-repo own/ds --dry-run)
echo "$out" | grep -q 'hf_corpus=lists/corpus.txt' || ko "corpus : hf_corpus non transmis : $out"
echo "$out" | grep -q 'corpus_repo=own/ds' || ko "corpus : corpus_repo non transmis : $out"
out=$(bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref r --target-repo demo-repo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --next-step verify-parallel --dry-run)
! echo "$out" | grep -qE 'hf_corpus=|corpus_repo=' || ko "corpus : arguments présents sans corpus : $out"
if bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo-repo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --hf-corpus '../x' --dry-run >/dev/null 2>&1; then
  ko "corpus : hf_corpus avec .. accepté"
fi
if bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo-repo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --corpus-repo 'bad repo' --dry-run >/dev/null 2>&1; then
  ko "corpus : corpus_repo invalide accepté"
fi
ok "corpus HF : transmis si renseigné, absent sinon, entrées invalides refusées"

# 3c) projet Python déclaré : même règle
out=$(bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --next-step verify-parallel --uv-project svc/app --dry-run)
grep -q 'uv_project=svc/app' <<< "$out" || ko "uv_project non transmis : $out"
out=$(bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --next-step verify-parallel --dry-run)
! grep -q 'uv_project=' <<< "$out" || ko "uv_project présent sans valeur : $out"
if bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --uv-project '../x' --dry-run >/dev/null 2>&1; then
  ko "uv_project avec .. accepté"
fi
ok "uv_project : transmis si renseigné, absent sinon, entrée invalide refusée"

# 4) features invalide → arrêt explicite fail-closed
if bash "$ADV" normalize-features --features "F0,not-a-feature" >/dev/null 2>&1; then
  ko "cas4 : token invalide doit échouer"
fi
if bash "$ADV" normalize-features --features "FEATURE0" >/dev/null 2>&1; then
  ko "cas4 : FEATURE0 doit échouer"
fi
if bash "$ADV" dispatch \
  --repo LordThiouk/lifeos-ci --ref r \
  --target-repo demo-repo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j \
  --features "bad!!" --dry-run >/dev/null 2>&1; then
  ko "cas4 : dispatch features invalide doit fail-closed"
fi
if bash "$ADV" may-auto-escalate --to max-parallel --features "??" >/dev/null 2>&1; then
  ko "cas4 : may-auto-escalate invalide doit fail-closed"
fi
ok "cas4 : features invalide → fail-closed"

# --- stop_after : arrêt propre après une étape ---
[ "$(bash "$ADV" apply-stop-after --step vera --successor serena --stop-after serena)" = serena ] \
  || ko "stop_after=serena doit laisser passer vera→serena"
[ "$(bash "$ADV" apply-stop-after --step serena --successor build-parallel --stop-after serena)" = pause-human ] \
  || ko "stop_after=serena doit arrêter après serena"
[ "$(bash "$ADV" apply-stop-after --step serena --successor build-parallel --stop-after "")" = build-parallel ] \
  || ko "stop_after vide doit garder la chaîne complète"
ok "stop_after : arrêt après l'étape visée seulement, vide = inchangé"

for pair in "vera serena" "serena serena" "vera max-global" "pause-human serena" "vera "; do
  bash "$ADV" check-stop-after --step "${pair%% *}" --stop-after "${pair#* }" \
    || ko "stop_after valide refusé : $pair"
done
for pair in "build-parallel serena" "close-prep max-global" "vera inconnu" "vera close-prep"; do
  if bash "$ADV" check-stop-after --step "${pair%% *}" --stop-after "${pair#* }" 2>/dev/null; then
    ko "stop_after accepté à tort : $pair"
  fi
done
ok "stop_after : inconnu ou déjà dépassé → refus"

out=$(bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --next-step serena --stop-after serena --dry-run)
grep -q 'stop_after=serena' <<< "$out" || ko "stop_after non transmis : $out"
out=$(bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo --branch feat/x \
  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --next-step serena --dry-run)
! grep -q 'stop_after=' <<< "$out" || ko "stop_after présent sans valeur : $out"
ok "stop_after : transmis au lien suivant, absent sinon"

WF="$root/../.github/workflows/isa-pipeline.yml"
[ "$(grep -c '^      stop_after:$' "$WF")" -eq 2 ] || ko "entrée stop_after absente d'un des deux déclencheurs"
# shellcheck disable=SC2016  # texte littéral cherché dans le workflow
grep -q 'check-stop-after --step "$next"' "$WF" || ko "route ne valide pas stop_after"
# shellcheck disable=SC2016  # texte littéral cherché dans le workflow
grep -q 'apply-stop-after --step "$NEXT"' "$WF" || ko "collect n'applique pas stop_after"
# shellcheck disable=SC2016  # texte littéral cherché dans le workflow
grep -q -- '--stop-after "$IN_STOP_AFTER"' "$WF" || ko "advance ne propage pas stop_after"
ok "stop_after : branché dans route, collect et advance"

echo "PASS isa-pipeline-advance-test"
