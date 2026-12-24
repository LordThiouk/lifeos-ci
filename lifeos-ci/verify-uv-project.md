# lifeos-ci : désigner le projet Python des tests bruts et exposer rustdoc (2026-12-24)

Dépôt lifeos-ci, branche `fix/verify-uv-project`, tête attendue `3a25326e5dc740162ac7af10a0e115f7d7841155`.
Une seule action : depuis la racine du dépôt cible, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie ni le script ni le correctif à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "b724f1936ed099caef78397e59b176ddf4112af301731c737728f1ec75fe608d  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : modifier un autre fichier, réécrire l'historique, pousser, merger, afficher un secret. Si la commande s'arrête, ne
corrige rien et ne contourne rien : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`. Si elle finit par
`SCRIPT TERMINÉ` : écris `{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=3a25326e5dc740162ac7af10a0e115f7d7841155
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
P=$(mktemp); awk '/^#PATCH-DEBUT#$/{f=1;next}/^#PATCH-FIN#$/{f=0}f' "$PROMPT" > "$P"
[ "$(sha256sum "$P" | cut -c1-64)" = 5840c61584a5a3edc8cc995bb608af9340e2f3d2ef6cb94aeb8ee6742109abca ] || stop "correctif altéré"
git apply --index --check "$P" || stop "correctif inapplicable"
git apply --index "$P"
[ "$(git diff --cached --name-only | LC_ALL=C sort | tr '\n' ' ')" = ".github/workflows/_agent-run.yml .github/workflows/fr-verify-parallel.yml .github/workflows/isa-pipeline.yml opencode/expose-rust.sh opencode/isa-pipeline-advance.sh opencode/tests/expose-rust-test.sh opencode/tests/isa-pipeline-advance-test.sh opencode/tests/verify-raw-tests-test.sh opencode/tests/verify-workflow-test.sh opencode/verify-raw-tests.sh " ] || stop "fichier inattendu"
for t in expose-rust verify-raw-tests verify-workflow isa-pipeline-advance; do bash "opencode/tests/$t-test.sh" > /tmp/t.log 2>&1 || { tail -20 /tmp/t.log; stop "test $t en échec"; }; echo "$t : $(tail -1 /tmp/t.log)"; done
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "fix(verify): désigner le projet Python des tests bruts et exposer rustdoc

Dans un dépôt à plusieurs projets uv, la porte des tests bruts n'en choisissait
aucun et pytest était introuvable. Entrée facultative uv_project, utilisée
seulement quand la commande ne désigne pas elle-même un projet, transmise par
fr-verify-parallel et isa-pipeline. rustdoc rejoint la toolchain exposée."
git show --stat --format='%H %an %s' HEAD
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#

## Correctif

#PATCH-DEBUT#
diff --git a/.github/workflows/_agent-run.yml b/.github/workflows/_agent-run.yml
index 573af8d..0a73180 100644
--- a/.github/workflows/_agent-run.yml
+++ b/.github/workflows/_agent-run.yml
@@ -90,6 +90,11 @@ on:
         required: false
         type: string
         default: "45"
+      uv_project:
+        description: "Optionnel : dossier relatif, dans la cible, du projet Python (pyproject.toml) à utiliser pour les tests bruts verify quand la commande n'en désigne aucun (dépôt à plusieurs projets). Vide = détection automatique."
+        required: false
+        type: string
+        default: ""
       verify_raw_timeout_minutes:
         description: "Timeout max par commande de test brute verify (défaut 15, plafonné à 110 = timeout du job)"
         required: false
@@ -205,6 +210,7 @@ jobs:
       LIFEOS_REF: ${{ inputs.lifeos_ref }}
       IN_TIMEOUT_MIN: ${{ inputs.timeout_minutes }}
       IN_VERIFY_RAW_TIMEOUT_MIN: ${{ inputs.verify_raw_timeout_minutes }}
+      IN_UV_PROJECT: ${{ inputs.uv_project }}
       IN_SILENCE_SEC: ${{ inputs.silence_seconds }}
       IN_TIMEOUT_MARGIN_MIN: ${{ inputs.timeout_margin_minutes }}
       IN_MODEL: ${{ inputs.model }}
@@ -313,6 +319,10 @@ jobs:
             || fail "timeout_minutes doit être entre 10 et 90"
           [[ "$IN_VERIFY_RAW_TIMEOUT_MIN" =~ ^[1-9][0-9]*$ ]] && [ "$IN_VERIFY_RAW_TIMEOUT_MIN" -le 110 ] \
             || fail "verify_raw_timeout_minutes doit être entre 1 et 110 (timeout du job)"
+          if [ -n "$IN_UV_PROJECT" ]; then
+            [[ "$IN_UV_PROJECT" =~ ^[A-Za-z0-9._][A-Za-z0-9._/-]*$ && "$IN_UV_PROJECT" != *..* ]] \
+              || fail "uv_project invalide (dossier relatif attendu)"
+          fi
           [[ "$IN_SILENCE_SEC" =~ ^[0-9]+$ ]] && [ "$IN_SILENCE_SEC" -ge 30 ] && [ "$IN_SILENCE_SEC" -le 3600 ] \
             || fail "silence_seconds doit être entre 30 et 3600"
           [[ "$IN_TIMEOUT_MARGIN_MIN" =~ ^[0-9]+$ ]] && [ "$IN_TIMEOUT_MARGIN_MIN" -ge 0 ] \
@@ -673,6 +683,9 @@ jobs:
           # Porte raw-tests : commandes générées depuis l'ISA à la base figée,
           # scellées root hors portée de l'agent (jamais lues depuis prompt.md).
           if [ "$READ_ONLY_TARGET" = true ]; then
+            # Projet déclaré absent : échec tout de suite, pas après l'agent.
+            [ -z "$IN_UV_PROJECT" ] || [ -f "target/$IN_UV_PROJECT/pyproject.toml" ] \
+              || { echo "::error::uv_project sans pyproject.toml dans la cible : $IN_UV_PROJECT"; exit 1; }
             base=$(awk -F'\t' '$2=="target"{print $3; exit}' "$STATE_DIR/bases" 2>/dev/null || true)
             [ -n "$base" ] || base=$(git -C target rev-parse HEAD)
             isa_base="$RUNNER_TEMP/oc/isa-base.$$.md"
@@ -1821,7 +1834,9 @@ jobs:
           mkdir -p "$RUNNER_TEMP/oc"
           cmds_file="$STATE_DIR/verify-test-cmds.txt"
           [ -f "$cmds_file" ] || { echo "::error::fichier de commandes scellé absent"; exit 1; }
-          bash "$TOOLS_DIR/opencode/verify-raw-tests.sh" run \
+          uv_args=()
+          [ -z "$IN_UV_PROJECT" ] || uv_args=(--uv-project "$IN_UV_PROJECT")
+          bash "$TOOLS_DIR/opencode/verify-raw-tests.sh" run "${uv_args[@]}" \
             --cmds-file "$cmds_file" --dir target --out "$raw" \
             --timeout-min "$IN_VERIFY_RAW_TIMEOUT_MIN" || true
           echo "::group::Sortie brute des tests"
diff --git a/.github/workflows/fr-verify-parallel.yml b/.github/workflows/fr-verify-parallel.yml
index 2468098..05b1c27 100644
--- a/.github/workflows/fr-verify-parallel.yml
+++ b/.github/workflows/fr-verify-parallel.yml
@@ -58,6 +58,11 @@ on:
         type: string
         required: false
         default: "28"
+      uv_project:
+        description: "Optionnel : dossier relatif, dans la cible, du projet Python (pyproject.toml) à utiliser pour les tests bruts verify quand la commande n'en désigne aucun (dépôt à plusieurs projets). Vide = détection automatique."
+        type: string
+        required: false
+        default: ""
       verify_raw_timeout_minutes:
         description: "Timeout max par commande de test brute verify (défaut 15, plafonné à 110 = timeout du job)"
         type: string
@@ -135,6 +140,11 @@ on:
         type: string
         required: false
         default: "28"
+      uv_project:
+        description: "Optionnel : dossier relatif, dans la cible, du projet Python (pyproject.toml) à utiliser pour les tests bruts verify quand la commande n'en désigne aucun (dépôt à plusieurs projets). Vide = détection automatique."
+        type: string
+        required: false
+        default: ""
       verify_raw_timeout_minutes:
         description: "Timeout max par commande de test brute verify (défaut 15, plafonné à 110 = timeout du job)"
         type: string
@@ -271,6 +281,7 @@ jobs:
       job_name: ${{ format('{0}-{1}', inputs.job_name, matrix.job_suffix) }}
       lifeos_ref: ${{ inputs.lifeos_ref }}
       timeout_minutes: ${{ inputs.timeout_minutes }}
+      uv_project: ${{ inputs.uv_project }}
       verify_raw_timeout_minutes: ${{ inputs.verify_raw_timeout_minutes }}
       silence_seconds: ${{ inputs.silence_seconds }}
       timeout_margin_minutes: ${{ inputs.timeout_margin_minutes }}
diff --git a/.github/workflows/isa-pipeline.yml b/.github/workflows/isa-pipeline.yml
index 75d429b..349c91e 100644
--- a/.github/workflows/isa-pipeline.yml
+++ b/.github/workflows/isa-pipeline.yml
@@ -19,6 +19,11 @@ on:
         type: string
         required: false
         default: ""
+      uv_project:
+        description: "Optionnel : dossier relatif, dans la cible, du projet Python (pyproject.toml) à utiliser pour les tests bruts verify quand la commande n'en désigne aucun (dépôt à plusieurs projets). Vide = détection automatique."
+        type: string
+        required: false
+        default: ""
       target_repo:
         description: "Dépôt cible « propriétaire/dépôt » sans le propriétaire (validé par la liste blanche targets/allowed-repos.sh dans _agent-run)"
         type: string
@@ -88,6 +93,11 @@ on:
         type: string
         required: false
         default: ""
+      uv_project:
+        description: "Optionnel : dossier relatif, dans la cible, du projet Python (pyproject.toml) à utiliser pour les tests bruts verify quand la commande n'en désigne aucun (dépôt à plusieurs projets). Vide = détection automatique."
+        type: string
+        required: false
+        default: ""
       target_repo:
         type: string
         required: true
@@ -308,6 +318,7 @@ jobs:
       target_repo: ${{ inputs.target_repo }}
       hf_corpus: ${{ inputs.hf_corpus }}
       corpus_repo: ${{ inputs.corpus_repo }}
+      uv_project: ${{ inputs.uv_project }}
       branch: ${{ inputs.branch }}
       isa_path: ${{ inputs.isa_path }}
       prompt_path: ${{ needs.route.outputs.prompt_path }}
@@ -744,6 +755,7 @@ jobs:
           IN_FEATURES: ${{ needs.route.outputs.features }}
           IN_HF_CORPUS: ${{ inputs.hf_corpus }}
           IN_CORPUS_REPO: ${{ inputs.corpus_repo }}
+          IN_UV_PROJECT: ${{ inputs.uv_project }}
           IN_DRY: ${{ needs.route.outputs.dry_run }}
         run: |
           ADV="$GITHUB_WORKSPACE/opencode/isa-pipeline-advance.sh"
@@ -799,6 +811,9 @@ jobs:
           if [ -n "${IN_CORPUS_REPO:-}" ]; then
             dispatch_args+=(--corpus-repo "$IN_CORPUS_REPO")
           fi
+          if [ -n "${IN_UV_PROJECT:-}" ]; then
+            dispatch_args+=(--uv-project "$IN_UV_PROJECT")
+          fi
           # Propager exactement le périmètre features du run parent (vide = ISA entière).
           if [ -n "${IN_FEATURES:-}" ]; then
             dispatch_args+=(--features "$IN_FEATURES")
diff --git a/opencode/expose-rust.sh b/opencode/expose-rust.sh
index e54a1d0..8379190 100755
--- a/opencode/expose-rust.sh
+++ b/opencode/expose-rust.sh
@@ -37,18 +37,21 @@ cmd_install() {
   b=$("$rustup" which cargo) || die "aucune toolchain Rust active"
   root=$(cd "$(dirname "$b")/.." && pwd -P)
   [ -x "$root/bin/rustc" ] || die "rustc absent de la toolchain"
+  # Sans rustdoc, « cargo test » échoue sur les doctests.
+  [ -x "$root/bin/rustdoc" ] || die "rustdoc absent de la toolchain"
   "${sudo_cmd[@]}" rm -rf "$dest"
   "${sudo_cmd[@]}" mkdir -p "$dest" "$links"
   "${sudo_cmd[@]}" cp -a "$root/bin" "$root/lib" "$dest/"
   [ "${#sudo_cmd[@]}" -eq 0 ] || "${sudo_cmd[@]}" chown -R root:root "$dest"
   "${sudo_cmd[@]}" chmod -R go-w "$dest"
-  for b in cargo rustc rustfmt cargo-fmt cargo-clippy clippy-driver; do
+  for b in cargo rustc rustdoc rustfmt cargo-fmt cargo-clippy clippy-driver; do
     [ -x "$dest/bin/$b" ] || continue
     "${sudo_cmd[@]}" ln -sfn "$dest/bin/$b" "$links/$b"
   done
   # Preuve dans l'environnement réduit, HOME vide compris.
   env -i PATH="$links:/usr/bin:/bin" HOME=/nonexistent cargo --version
   env -i PATH="$links:/usr/bin:/bin" HOME=/nonexistent rustc --version
+  env -i PATH="$links:/usr/bin:/bin" HOME=/nonexistent rustdoc --version
 }
 
 case "${1-}" in
diff --git a/opencode/isa-pipeline-advance.sh b/opencode/isa-pipeline-advance.sh
index cfeff06..380d579 100755
--- a/opencode/isa-pipeline-advance.sh
+++ b/opencode/isa-pipeline-advance.sh
@@ -10,7 +10,7 @@
 #     --repo OWNER/NAME --ref REF \
 #     --target-repo R --branch B --isa-path I --job-name J \
 #     [--pr-number N] [--max-parallel N] [--timeout-minutes N] \
-#     [--next-step N] [--step-status S] [--prompt-path P] [--hf-corpus F] [--corpus-repo R] \
+#     [--next-step N] [--step-status S] [--prompt-path P] [--hf-corpus F] [--corpus-repo R] [--uv-project D] \
 #     [--features CSV] [--dry-run]
 #
 # Règles :
@@ -274,7 +274,7 @@ cmd_may_auto_escalate() {
 cmd_dispatch() {
   local repo="" ref="" target="" branch="" isa="" job="" pr=""
   local max_parallel=$DEFAULT_MAX_PARALLEL timeout_min=$DEFAULT_TIMEOUT_MINUTES
-  local next_step="" step_status="" prompt_path="" features="" hf_corpus="" corpus_repo=""
+  local next_step="" step_status="" prompt_path="" features="" hf_corpus="" corpus_repo="" uv_project=""
   local dry=0
   while [ $# -gt 0 ]; do
     case "$1" in
@@ -292,6 +292,7 @@ cmd_dispatch() {
       --prompt-path) prompt_path=${2-}; shift 2 ;;
       --hf-corpus) hf_corpus=${2-}; shift 2 ;;
       --corpus-repo) corpus_repo=${2-}; shift 2 ;;
+      --uv-project) uv_project=${2-}; shift 2 ;;
       --features) features=${2-}; shift 2 ;;
       --dry-run) dry=1; shift ;;
       -h|--help) usage ;;
@@ -353,6 +354,11 @@ cmd_dispatch() {
     [[ "$corpus_repo" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || die "dispatch : corpus_repo invalide"
     args+=(-f "corpus_repo=$corpus_repo")
   fi
+  if [ -n "$uv_project" ]; then
+    [[ "$uv_project" =~ ^[A-Za-z0-9._][A-Za-z0-9._/-]*$ && "$uv_project" != *..* ]] \
+      || die "dispatch : uv_project invalide"
+    args+=(-f "uv_project=$uv_project")
+  fi
 
   if [ "$dry" -eq 1 ]; then
     printf 'DRY'
diff --git a/opencode/tests/expose-rust-test.sh b/opencode/tests/expose-rust-test.sh
index e9bef1a..0a3fda8 100755
--- a/opencode/tests/expose-rust-test.sh
+++ b/opencode/tests/expose-rust-test.sh
@@ -19,13 +19,14 @@ ok "détection d'un projet Rust"
 
 # --- 2. installation avec une fausse toolchain ------------------------------
 tc="$tmp/home/.rustup/toolchains/t"; mkdir -p "$tc/bin" "$tc/lib"
-for b in cargo rustc rustfmt; do
+for b in cargo rustc rustdoc rustfmt; do
   printf '#!/bin/sh\necho "%s 1.0 (test)"\n' "$b" > "$tc/bin/$b"; chmod 0777 "$tc/bin/$b"
 done
 printf '#!/bin/sh\necho "%s/bin/cargo"\n' "$tc" > "$tmp/rustup"; chmod +x "$tmp/rustup"
 out=$(SUDO='' RUSTUP_BIN="$tmp/rustup" RUST_DEST="$tmp/opt" RUST_LINKS="$tmp/links" bash "$script" install)
 grep -q 'cargo 1.0' <<< "$out" || ko "cargo invisible du PATH minimal : $out"
 grep -q 'rustc 1.0' <<< "$out" || ko "rustc invisible du PATH minimal : $out"
+grep -q 'rustdoc 1.0' <<< "$out" || ko "rustdoc invisible du PATH minimal : $out"
 [ "$(readlink "$tmp/links/cargo")" = "$tmp/opt/bin/cargo" ] || ko "lien hors de la copie isolée"
 [ -z "$(find "$tmp/opt" -type f -perm /022)" ] || ko "copie modifiable par un autre compte"
 [ ! -e "$tmp/links/cargo-clippy" ] || ko "lien créé vers un outil absent"
diff --git a/opencode/tests/isa-pipeline-advance-test.sh b/opencode/tests/isa-pipeline-advance-test.sh
index 7e339e7..19da31b 100755
--- a/opencode/tests/isa-pipeline-advance-test.sh
+++ b/opencode/tests/isa-pipeline-advance-test.sh
@@ -233,6 +233,19 @@ if bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo-r
 fi
 ok "corpus HF : transmis si renseigné, absent sinon, entrées invalides refusées"
 
+# 3c) projet Python déclaré : même règle
+out=$(bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo --branch feat/x \
+  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --next-step verify-parallel --uv-project svc/app --dry-run)
+grep -q 'uv_project=svc/app' <<< "$out" || ko "uv_project non transmis : $out"
+out=$(bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo --branch feat/x \
+  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --next-step verify-parallel --dry-run)
+! grep -q 'uv_project=' <<< "$out" || ko "uv_project présent sans valeur : $out"
+if bash "$ADV" dispatch --repo LordThiouk/lifeos-ci --ref r --target-repo demo --branch feat/x \
+  --isa-path MEMORY/WORK/demo/ISA.md --job-name j --uv-project '../x' --dry-run >/dev/null 2>&1; then
+  ko "uv_project avec .. accepté"
+fi
+ok "uv_project : transmis si renseigné, absent sinon, entrée invalide refusée"
+
 # 4) features invalide → arrêt explicite fail-closed
 if bash "$ADV" normalize-features --features "F0,not-a-feature" >/dev/null 2>&1; then
   ko "cas4 : token invalide doit échouer"
diff --git a/opencode/tests/verify-raw-tests-test.sh b/opencode/tests/verify-raw-tests-test.sh
index b4a7fcb..d8763f9 100755
--- a/opencode/tests/verify-raw-tests-test.sh
+++ b/opencode/tests/verify-raw-tests-test.sh
@@ -892,5 +892,61 @@ for opt in "--directory service" "-C service" "--project service"; do
   fi
 done
 
+# --- 9. projet uv déclaré (--uv-project) : dépôt à plusieurs projets ---
+# Le test vit hors de tout projet : sans déclaration, aucun projet n'est imposé et
+# un vrai uv ne trouverait pas pytest.
+multi="$T/multi"
+mkdir -p "$multi/engine/tests" "$multi/svc/tests" "$multi/aux/inv"
+printf '[project]\nname = "s"\n' > "$multi/svc/pyproject.toml"
+printf 'version = 1\n' > "$multi/svc/uv.lock"
+printf '[project]\nname = "i"\n' > "$multi/aux/inv/pyproject.toml"
+: > "$multi/engine/tests/test_x.py"
+: > "$multi/svc/tests/test_y.py"
+mkdir -p "$T/dehors"; printf '[project]\nname = "o"\n' > "$T/dehors/pyproject.toml"
+ln -s "$T/dehors" "$multi/evade"
+multi_abs=$(cd "$multi" && pwd -P)
+strict_bin="$T/uv-strict-bin"
+mkdir -p "$strict_bin"
+cat > "$strict_bin/uv" <<'EOF'
+#!/bin/sh
+printf 'uv_project=%s\n' "${UV_PROJECT:-}"
+printf 'uv_venv=%s\n' "${UV_PROJECT_ENVIRONMENT:-}"
+printf 'uv_frozen=%s\n' "${UV_FROZEN:-}"
+case " $* " in *" --project "*) ;; *)
+  [ -n "${UV_PROJECT:-}" ] || { echo 'error: Failed to spawn: `pytest`'; exit 2; } ;;
+esac
+echo "============================= test session starts =============================="
+echo "============================== 1 passed in 0.01s ==============================="
+EOF
+chmod +x "$strict_bin/uv"
+run9() { # <commande> <log> [options…]
+  printf '%s\n' "$1" > "$T/c9"; local log=$2; shift 2
+  VERIFY_RAW_TESTS_BIN="$strict_bin" bash "$S" run --cmds-file "$T/c9" --dir "$multi" --out "$log" "$@" >"$T/o9" 2>&1
+}
+rc=0; run9 'uv run pytest engine/tests/test_x.py' "$T/9a.log" || rc=$?
+eq "$rc" "1" "9a deux projets sans déclaration -> échec (pytest introuvable)"
+rc=0; run9 'uv run pytest engine/tests/test_x.py' "$T/9b.log" --uv-project svc || rc=$?
+eq "$rc" "0" "9b projet déclaré -> code 0"
+eq "$(sed -n 's/^uv_project=//p' "$T/9b.log")" "$multi_abs/svc" "9c UV_PROJECT = projet déclaré"
+eq "$(sed -n 's/^uv_frozen=//p' "$T/9b.log")" "1" "9d uv.lock du projet déclaré respecté"
+case "$(sed -n 's/^uv_venv=//p' "$T/9b.log")" in
+  ""|"$multi_abs"*) ko "9e venv absent ou dans la cible" ;;
+  *) ok "9e venv hors de la cible" ;;
+esac
+eq "$(bash "$S" gate --log "$T/9b.log" 2>&1)" "PASS" "9f porte PASS avec le projet déclaré"
+rc=0; run9 'uv run pytest svc/tests/test_y.py' "$T/9g.log" --uv-project aux/inv || rc=$?
+eq "$(sed -n 's/^uv_project=//p' "$T/9g.log")" "$multi_abs/svc" "9g le chemin de la commande prime"
+rc=0; run9 'uv run --project aux/inv pytest engine/tests/test_x.py' "$T/9h.log" --uv-project svc || rc=$?
+eq "$rc:$(sed -n 's/^uv_project=//p' "$T/9h.log")" "0:" "9h l'option explicite de la commande prime"
+for bad in ../dehors /tmp absent engine evade 'a b' -x; do
+  rc=0; rm -f "$T/9i.log"
+  run9 'uv run pytest engine/tests/test_x.py' "$T/9i.log" --uv-project "$bad" || rc=$?
+  if [ "$rc" -eq 2 ] && [ ! -s "$T/9i.log" ]; then
+    ok "9i projet refusé avant toute commande : $bad"
+  else
+    ko "9i projet accepté : $bad (rc=$rc)"
+  fi
+done
+
 echo "résumé : $pass ok, $fail ko"
 [ "$fail" -eq 0 ]
diff --git a/opencode/tests/verify-workflow-test.sh b/opencode/tests/verify-workflow-test.sh
index ad53600..45ed8c8 100755
--- a/opencode/tests/verify-workflow-test.sh
+++ b/opencode/tests/verify-workflow-test.sh
@@ -187,9 +187,20 @@ for section in ("workflow_dispatch", "workflow_call"):
     ins = von[section]["inputs"]
     assert str(ins["verify_raw_timeout_minutes"]["default"]) == "15"
     assert str(ins["silence_seconds"]["default"]) == "360"
+    assert ins["uv_project"]["default"] == "" and ins["uv_project"]["required"] is False
     assert str(ins["timeout_margin_minutes"]["default"]) == "5"
 vwith = vp["jobs"]["verify"]["with"]
 assert vwith["verify_raw_timeout_minutes"] == "${{ inputs.verify_raw_timeout_minutes }}"
+# Projet Python déclaré : facultatif, transmis de bout en bout, générique.
+assert vwith["uv_project"] == "${{ inputs.uv_project }}"
+assert inputs["uv_project"]["default"] == ""
+assert "--uv-project" in raw and "IN_UV_PROJECT" in raw
+ip = yaml.safe_load(open(wf + "/isa-pipeline.yml"))
+for section in ip[True].values():
+    if isinstance(section, dict) and "inputs" in section:
+        assert section["inputs"]["uv_project"]["default"] == ""
+assert ip["jobs"]["isa-verify"]["with"]["uv_project"] == "${{ inputs.uv_project }}"
+assert '--uv-project "$IN_UV_PROJECT"' in open(wf + "/isa-pipeline.yml").read()
 assert vwith["silence_seconds"] == "${{ inputs.silence_seconds }}"
 assert vwith["timeout_margin_minutes"] == "${{ inputs.timeout_margin_minutes }}"
 
diff --git a/opencode/verify-raw-tests.sh b/opencode/verify-raw-tests.sh
index d5133c5..09f5c83 100755
--- a/opencode/verify-raw-tests.sh
+++ b/opencode/verify-raw-tests.sh
@@ -4,8 +4,8 @@
 #   opencode/verify-raw-tests.sh validate-cmd <commande>
 #   opencode/verify-raw-tests.sh extract-cmds --prompt <fichier>
 #   opencode/verify-raw-tests.sh extract-cmds --cmds-file <fichier>
-#   opencode/verify-raw-tests.sh run --cmds-file <fichier> --dir <dépôt> --out <log> [--timeout-min N]
-#   opencode/verify-raw-tests.sh run --prompt <fichier> --dir <dépôt> --out <log> [--timeout-min N]
+#   opencode/verify-raw-tests.sh run --cmds-file <fichier> --dir <dépôt> --out <log> [--timeout-min N] [--uv-project D]
+#   opencode/verify-raw-tests.sh run --prompt <fichier> --dir <dépôt> --out <log> [--timeout-min N] [--uv-project D]
 #   opencode/verify-raw-tests.sh gate --log <fichier> [--patterns <fichier>]
 #   opencode/verify-raw-tests.sh empty-hash <hash>
 #
@@ -17,6 +17,9 @@
 #                sortie complète dans --out ET sur stdout, rc=1 si une commande échoue.
 #                validate-cmd s'applique à chaque commande, quel que soit le mode
 #                (--cmds-file ou --prompt) : fail-closed sur les deux.
+#                --uv-project : dossier relatif d'un projet uv de --dir, utilisé quand
+#                la commande ne désigne pas elle-même un projet (dépôt à plusieurs
+#                projets). Dossier invalide → échec avant toute commande.
 # gate         : PASS (code 0) ou BLOCK <raison> (code 1) selon raw-test-patterns.txt.
 # empty-hash   : BLOCK (code 1) si le hash vaut le SHA-256 du contenu vide.
 set -euo pipefail
@@ -24,7 +27,7 @@ set -euo pipefail
 PROG=${0##*/}
 die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
 usage() {
-  sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//' >&2
+  sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//' >&2
   exit 2
 }
 
@@ -299,8 +302,20 @@ uv_project_hash() {
   printf '%s' "$1" | sha256sum | awk '{print substr($1, 1, 12)}'
 }
 
+# Projet uv déclaré par l'appelant : relatif, sans « .. », réellement sous la cible.
+uv_declared_project() {
+  local dir_real real
+  [[ "$2" =~ ^[A-Za-z0-9._][A-Za-z0-9._/-]*$ ]] || return 1
+  if tok_dotdot "$2"; then return 1; fi
+  dir_real=$(cd -P -- "$1" 2>/dev/null && pwd -P) || return 1
+  real=$(uv_real_dir_in_dir "$dir_real" "$dir_real/$2") || return 1
+  uv_real_path_in_dir "$dir_real" "$real/pyproject.toml" >/dev/null 2>&1 || return 1
+  [ -f "$real/pyproject.toml" ] || return 1
+  printf '%s\n' "$real"
+}
+
 cmd_run() {
-  local prompt="" cmds_file="" dir="" out="" timeout_min=15
+  local prompt="" cmds_file="" dir="" out="" timeout_min=15 uv_project=""
   while [ "$#" -gt 0 ]; do
     case "$1" in
       --prompt) [ "$#" -ge 2 ] || die "--prompt sans valeur"; prompt=$2; shift 2 ;;
@@ -308,6 +323,7 @@ cmd_run() {
       --dir) [ "$#" -ge 2 ] || die "--dir sans valeur"; dir=$2; shift 2 ;;
       --out) [ "$#" -ge 2 ] || die "--out sans valeur"; out=$2; shift 2 ;;
       --timeout-min) [ "$#" -ge 2 ] || die "--timeout-min sans valeur"; timeout_min=$2; shift 2 ;;
+      --uv-project) [ "$#" -ge 2 ] || die "--uv-project sans valeur"; uv_project=$2; shift 2 ;;
       -h|--help) usage ;;
       *) die "run : option inconnue : $1" ;;
     esac
@@ -324,6 +340,11 @@ cmd_run() {
   [ -n "$dir" ] && [ -d "$dir" ] || die "run : dossier cible introuvable"
   [ -n "$out" ] || die "run : --out requis"
   [[ "$timeout_min" =~ ^[1-9][0-9]*$ ]] || die "run : --timeout-min invalide"
+  local uv_project_real=""
+  if [ -n "$uv_project" ]; then
+    uv_project_real=$(uv_declared_project "$dir" "$uv_project") \
+      || die "run : --uv-project invalide (dossier relatif de la cible contenant pyproject.toml attendu)"
+  fi
   mkdir -p "$(dirname "$out")"
   : > "$out"
 
@@ -411,7 +432,7 @@ cmd_run() {
         explicit_real=$explicit_proj
       elif [ "$cmd_uses_uv" -eq 1 ] && [ "$root_pyproject" -eq 0 ]; then
         proj_dir=$(uv_resolve_subproject "$dir_abs" "$cmd") || proj_status=$?
-        if [ "$proj_status" -eq 2 ]; then
+        if [ "$proj_status" -eq 2 ] && [ -z "$uv_project_real" ]; then
           printf '%s\n' '### uv: plusieurs sous-projets possibles, aucun projet imposé' | tee -a "$out"
           proj_dir=""
         elif [ -n "$proj_dir" ]; then
@@ -422,6 +443,12 @@ cmd_run() {
           fi
         fi
       fi
+      # Projet déclaré : seulement si la commande n'en désigne aucun.
+      if [ -z "$proj_dir" ] && [ "$explicit_status" -ne 0 ] \
+        && [ "$cmd_uses_uv" -eq 1 ] && [ -n "$uv_project_real" ]; then
+        proj_dir=$uv_project_real
+        printf '### uv: projet déclaré %s\n' "$uv_project" | tee -a "$out"
+      fi
       if [ -n "$proj_dir" ]; then
         if [ -z "$explicit_real" ]; then
           env_args+=("UV_PROJECT=$proj_dir")
#PATCH-FIN#
