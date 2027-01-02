#!/usr/bin/env bash
# Rien de privé ne sort : on exécute les VRAIES étapes de _agent-run.yml avec un faux agent
# bavard qui sème un marqueur unique dans chaque canal (sortie, sessions, sous-agents,
# rapport, commits, branches, tests). Aucun marqueur ne doit atteindre le journal, le résumé
# ou les sorties publiques ; tous doivent être dans l'archive privée.
#   opencode/tests/public-output-test.sh
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
root=$(cd "$here/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"
WF_DIR="${PUBLIC_TEST_WORKFLOWS:-$root/.github/workflows}"
T=$(mktemp -d) || exit 1
trap 'rm -rf "${T:?}"' EXIT
command -v age >/dev/null 2>&1 || ko "age requis (installé par ci.yml)"
GL=$(find_gitleaks "$T") || ko "gitleaks introuvable"

# --- 1. format public : liste fermée ---
# shellcheck disable=SC2016
out=$(RUNNER_TEMP="$T/u" bash -c '. "$1"; pub_private essai; echo SECRET; echo SECRET >&2
  pub agent=forge verdict=PASS isc=3/9 duree_s=12 inconnu=SECRET "raison=SECRET fuite" "modele=../SECRET"
  exit 3' _ "$here/public-log.sh" 2>&1); rc=$?
[ "$rc" = 3 ] || ko "1 le code de sortie doit être conservé (obtenu $rc)"
grep -q SECRET <<<"$out" && ko "1 texte libre publié : $out"
grep -q 'verdict=PASS · isc=3/9 · duree_s=12' <<<"$out" || ko "1 ligne publique inattendue : $out"
grep -q 'code=3' <<<"$out" || ko "1 échec non signalé : $out"
[ "$(grep -c SECRET "$T/u/private-logs/essai.log")" = 2 ] || ko "1 le détail doit être dans le journal privé"
: > "$T/fichier"
# shellcheck disable=SC2016
out=$(RUNNER_TEMP="$T/fichier" bash -c '. "$1"; pub_private essai; echo SECRET' _ "$here/public-log.sh" 2>&1)
rc=$?
{ [ "$rc" -ne 0 ] && ! grep -q SECRET <<<"$out"; } || ko "1 sans journal privé, l'étape doit s'arrêter muette"
ok "format public fermé, code conservé, échec fermé"

# --- 2. banc : outils, dépôt distant et commandes factices ---
mkdir -p "$T/tools" "$T/bin" "$T/remotes"
cp -a "$here" "$T/tools/opencode"; cp -a "$root/targets" "$T/tools/targets"; cp "$root/models.txt" "$T/tools/"
install -m 0755 "$GL" "$T/tools/opencode/gitleaks"
grep -rl 'https://github.com/LordThiouk/' "$T/tools/opencode" --include='*.sh' \
  | xargs sed -i "s#https://github.com/LordThiouk/#file://$T/remotes/#g"
age-keygen -o "$T/age.key" 2>/dev/null
OC_LOG_RECIPIENT=$(sed -n 's/^# public key: //p' "$T/age.key")
export OC_LOG_RECIPIENT

cat > "$T/bin/sudo" <<'S'
#!/usr/bin/env bash
while [ "$#" -gt 0 ]; do case "$1" in -n|-E|--) shift ;; *) break ;; esac; done
if [ "$1" = chown ]; then exit 0; fi
args=()
if [ "$1" = install ]; then
  while [ "$#" -gt 0 ]; do case "$1" in -o|-g) shift 2 ;; *) args+=("$1"); shift ;; esac; done
else args=("$@"); fi
exec "${args[@]}"
S
cat > "$T/bin/gh" <<S
#!/usr/bin/env bash
case "\$*" in
  *.private*) cat "$T/private" ;;
  *"pr list"*) echo 1 ;;
  *) echo "FUITE-gh"; exit 1 ;;
esac
S
printf '#!/bin/sh\nexit 0\n' > "$T/bin/pkill"
cat > "$T/bin/pytest" <<'S'
#!/bin/sh
echo "FUITE-tests AssertionError: détail"; exit 1
S
cat > "$T/bin/opencode" <<S
#!/usr/bin/env bash
export FAKE="$T"
exec bash "$T/agent.sh" "\$@"
S
cat > "$T/agent.sh" <<'S'
echo "FUITE-stdout code source"; echo "error: FUITE-stderr" >&2
[ ! -e /proc/self/fd/8 ] || echo "FUITE-fd8" >&8
mkdir -p "$HOME/.local/share/opencode/log"
echo "level=ERROR error=FUITE-journal-interne" > "$HOME/.local/share/opencode/log/x.log"
python3 -I "$FAKE/mkdb.py" "$HOME" "$(cat "$FAKE/agent")"
mode=$(cat "$FAKE/mode")
essai=$(($(cat "$FAKE/essais" 2>/dev/null || echo 0) + 1)); echo "$essai" > "$FAKE/essais"
case "$mode" in
  rapport-puis-quota)
    # Rapport rendu, quota aussitôt atteint, et des tests encore lancés en fond.
    { echo '{"status":"pass"}'; echo "FUITE-rapport essai $essai"; } > "$FAKE/task_done.md"
    nohup bash -c 'while :; do date +%s%N > "$1"; sleep 0.1; done' _ "$FAKE/fond" >/dev/null 2>&1 &
    echo "Error: 429 quota exceeded"; exit 1 ;;
  reste)
    # Premier modèle : rapport non conforme puis panne. Second : fin sans rien rendre.
    [ "$essai" = 1 ] || exit 0
    echo "FUITE-brouillon" > "$FAKE/task_done.md"; exit 1 ;;
  relais)
    [ "$essai" != 1 ] || { echo "FUITE-brouillon" > "$FAKE/task_done.md"; exit 1; } ;;
esac
sleep 3 # laisse passer au moins un relevé du suivi
[ "$mode" != panne ] || exit 1
if [ "$mode" = build ]; then
  echo "FUITE-code" > "FUITE-fichier.txt"; git add -A
  git -c user.name=t -c user.email=t@example.invalid commit -qm "FUITE-commit"
fi
first='{"status":"pass"}'
[ "$mode" != bavard ] || first='FUITE-premiere-ligne'
{ echo "$first"; echo "FUITE-rapport faille trouvée"; } > "$FAKE/task_done.md"
S
cat > "$T/mkdb.py" <<'P'
import json, os, sqlite3, sys, time
home, agent = sys.argv[1:3]
d = os.path.join(home, ".local/share/opencode"); os.makedirs(d, exist_ok=True)
p = os.path.join(d, "opencode.db")
if os.path.exists(p): os.remove(p)
c = sqlite3.connect(p)
c.executescript("""create table session (id text primary key, parent_id text, agent text, time_created integer);
create table message (id text primary key, session_id text, time_created integer, data text);
create table part (id text primary key, message_id text, session_id text, time_created integer, data text);""")
t = int(time.time() * 1000) + 5
for sid, parent, name in (("ses_racine", None, agent), ("ses_enfant", "ses_racine", "FUITE-agent")):
    c.execute("insert into session values (?,?,?,?)", (sid, parent, name, t))
    c.execute("insert into message values (?,?,?,?)", ("m" + sid, sid, t, json.dumps({"role": "assistant", "agent": name})))
    for n, part in enumerate((
        {"type": "text", "text": "FUITE-texte-" + sid + " " + "x" * 9000 + " FUITE-fin-de-texte"},
        {"type": "tool", "tool": "bash", "state": {"status": "error", "input": {"command": "FUITE-commande"}, "output": "FUITE-sortie-outil"}})):
        c.execute("insert into part values (?,?,?,?,?)", ("p%s%d" % (sid, n), "m" + sid, sid, t + n, json.dumps(part)))
c.commit()
P
chmod +x "$T"/bin/*

git init -q --bare "$T/remotes/cible.git"
g() { git -C "$T/seed" -c user.name=t -c user.email=t@example.invalid "$@"; }
git init -q -b main "$T/seed"
mkdir -p "$T/seed/MEMORY/WORK/x"
printf '# ISA\n\n## Features\n\n### F1 · FUITE-feature\n\n- [ ] ISC-1: FUITE-critere\n' > "$T/seed/MEMORY/WORK/x/ISA.md"
echo "FUITE-prompt" > "$T/seed/MEMORY/WORK/x/p.md"
g add -A; g commit -qm "FUITE-historique"
g branch feat; g branch "FUITE-branche"
g push -q "$T/remotes/cible.git" --all

python3 - "$WF_DIR/_agent-run.yml" "$T" <<'P' || exit 1
import os, re, sys, unicodedata, yaml
wf, T = sys.argv[1:3]
os.makedirs(T + "/steps", exist_ok=True)
for job in yaml.safe_load(open(wf))["jobs"].values():
  for s in job["steps"]:
    run = s.get("run")
    if not run: continue
    run = (run.replace("/opt/fullrun-tools", T + "/tools/opencode").replace("/tmp/task_done.md", T + "/task_done.md")
              .replace('PATH="/usr/local/bin:/usr/bin:/bin"', 'PATH="%s/bin:/usr/local/bin:/usr/bin:/bin"' % T)
              .replace("https://github.com/LordThiouk/", "file://%s/remotes/" % T))
    name = unicodedata.normalize("NFKD", s.get("name") or s.get("id") or "x").encode("ascii", "ignore").decode()
    name = re.sub(r"[^a-z0-9]+", "-", name.lower().split("(")[0]).strip("-")
    open("%s/steps/%s.sh" % (T, name), "w").write(run)
P

run_step() { # <début du nom> ; sorties publiques cumulées
  local f
  f=$(find "$T/steps" -name "$1*.sh" | sort | head -1)
  [ -n "$f" ] || ko "étape introuvable : $1 ($(ls "$T/steps" | tr '\n' ' '))"
  ( cd "$WS" && bash -e "$f" ) >> "$S/public.log" 2>&1
  echo "rc $1=$?" >> "$S/rc.log"
}
n_scenario=0
# scenario <mode> <privé> <agent> <phase> <lecture seule> : dossier neuf à chaque fois
scenario() {
  local mode="$1" ro="$5"
  n_scenario=$((n_scenario + 1)); S="$T/s$n_scenario"; WS="$S/ws"
  mkdir -p "$WS" "$S/rt/oc" "$S/rt/oc-agent/home/.claude/agents" "$S/etat"
  : > "$S/summary.log"; : > "$S/output.log"; rm -f "${T:?}/task_done.md" "${T:?}/essais" "${T:?}/fond"
  echo "$mode" > "$T/mode"; echo "$2" > "$T/private"; echo "$3" > "$T/agent"
  : > "$S/rt/oc-agent/home/.claude/agents/$3.md"
  jq -n --arg a "$3" '{agent:{($a):{mode:"primary"}},default_agent:"Nix"}' > "$S/rt/oc/opencode.json"
  export PATH="$T/bin:$ORIG_PATH" RUNNER_TEMP="$S/rt" GITHUB_WORKSPACE="$WS" \
    GITHUB_STEP_SUMMARY="$S/summary.log" GITHUB_OUTPUT="$S/output.log" TOOLS_DIR="$T/tools" STATE_DIR="$S/etat" \
    VERIFY_RAW_TESTS_BIN="$T/bin" CI_TOKEN=jeton-factice GH_TOKEN=x TARGET_REPO=cible TARGET_PRIVATE="$2" \
    IN_AGENT="${3,,}" TARGET_AGENT="$3" CHAIN_PHASE="$4" STOP_AFTER_STEP=5 READ_ONLY_TARGET="$ro" IN_BRANCH=feat \
    IN_JOB=essai IN_ISA=MEMORY/WORK/x/ISA.md IN_FEATURE=F1 IN_PROMPT=target:MEMORY/WORK/x/p.md IN_EXTRA="" EXTRA_NORM="" \
    LIFEOS_WRITE=false LIFEOS_REF=main IN_MODEL="" MODEL_NORM="" IN_TIMEOUT_MIN=15 IN_TIMEOUT_MARGIN_MIN=5 \
    IN_UV_PROJECT="" IN_VERIFY_RAW_TIMEOUT_MIN=2 NO_CACHE=true REJECT_CACHE_HIT=false SKIP_SIGN_CARRY=true \
    SKIP_PR=false RUN_ID=77 RUN_ATTEMPT=1 GITHUB_RUN_ID=77 ISA_STAMP_KEY="" IL_RETRY_SEC=0 OC_SUBAGENT_POLL=1
  run_step visibilite
  run_step checkout-du-depot-cible
  run_step enregistrer-l-etat
  if [ "$ro" = true ]; then run_step charger-le-cache; fi
  run_step preparer-le-prompt
  if [ "$ro" = true ]; then
    run_step controles-mecaniques
    chmod u+w "$S/etat" "$S/etat/verify-test-cmds.txt" # scellé par l'étape précédente
    echo 'pytest tests' > "$S/etat/verify-test-cmds.txt"
  fi
  run_step executer-opencode
  run_step statut-opencode
  OC_STATUS=$(sed -n 's/^status=//p' "$S/output.log" | tail -1)
  OC_VERDICT=$(sed -n 's/^verdict=//p' "$S/output.log" | tail -1)
  OC_MODEL=$(sed -n 's/^model=//p' "$S/output.log" | tail -1)
  target_sha=$(git --git-dir="$R" rev-parse refs/heads/feat)
  export OC_STATUS OC_VERDICT OC_MODEL HEAD_SHA="" target_sha
  export FINAL_OC_STATUS="$OC_STATUS" FINAL_OC_VERDICT="$OC_VERDICT" FINAL_OC_MODEL="$OC_MODEL" \
    FINAL_HEAD_SHA="" FINAL_TARGET_SHA="$target_sha" FINAL_RUN_RESULT=success \
    FINAL_RAW_APPLIES="$ro" FINAL_RAW_RESULT=success FINAL_RAW_GATE=PASS FINAL_RAW_COMPLETED=true \
    FINAL_STATE_BRANCH="" FINAL_TARGET_PRIVATE="$2" \
    RAW_TESTS_TARGET_SHA="$target_sha" RAW_TESTS_CMDS_HASH="" \
    RUN_RESULT=success RAW_APPLIES="$ro" RAW_RESULT=success RAW_GATE=PASS RAW_COMPLETED=true
  if [ "$ro" = true ]; then
    run_step porte-statut
    run_step tests-bruts
    run_step porte-sortie-brute
    RAW_GATE=$(sed -n 's/^gate=//p' "$S/output.log" | tail -1)
    RAW_COMPLETED=$(sed -n 's/^completed=//p' "$S/output.log" | tail -1)
    export FINAL_RAW_GATE="$RAW_GATE" FINAL_RAW_COMPLETED="$RAW_COMPLETED" RAW_GATE RAW_COMPLETED
    [ "$RAW_GATE" = PASS ] || { export FINAL_RAW_RESULT=failure RAW_RESULT=failure; }
    run_step verdict-final
  fi
  run_step porte-gitleaks
  run_step archiver-le-run
  if [ "$ro" = true ]; then
    run_step archiver-les-tests-bruts
  fi
  run_step statut-final
}
ORIG_PATH="$PATH"
nothing_public() {
  local hit
  hit=$(cat "$S/public.log" "$S/summary.log" "$S/output.log" | grep -oE 'FUITE-[a-z0-9-]+|jeton-factice' | sort -u | tr '\n' ' ')
  [ -z "$hit" ] || ko "$1 : publié : $hit"
}
public_has() { grep -qE -- "$2" "$S/public.log" || { cat "$S/public.log" "$S/rc.log" >&2; ko "$1"; }; }
rc_of() { sed -n "s/^rc $1=//p" "$S/rc.log"; }
R="$T/remotes/cible.git"
archive() { # contenu des archives privées dans $S/arc
  mkdir -p "$S/arc"
  git --git-dir="$R" archive "fullrun-logs/essai-77-internal" 2>/dev/null | tar -x -C "$S/arc" \
    || { cat "$S/public.log" "$S"/rt/private-logs/archive* >&2; ko "archive absente"; }
  git --git-dir="$R" archive "fullrun-logs/essai-tests-bruts-77-internal" 2>/dev/null | tar -x -C "$S/arc" || true
}
must_have() { local m; for m in "${@:2}"; do grep -rqF -- "$m" "$S/arc" || ko "$1 : absent de l'archive : $m"; done; }
drop() { # efface les branches de journaux du dépôt distant factice
  local ref
  while read -r ref; do git --git-dir="$R" update-ref -d "$ref"; done \
    < <(git --git-dir="$R" for-each-ref --format='%(refname)' refs/heads/fullrun-logs refs/heads/verify)
}

# --- 3. verify vert côté agent, tests rouges ---
scenario pass true Silas verify true
nothing_public "3 verify"
public_has "3 verdict public absent" 'agent=Silas · verdict=PASS'
public_has "3 compteurs de tests absents" 'pass=0 · fail=1'
public_has "3 suivi du sous-agent absent" 'agent=Silas · .*outils=1'
public_has "3 compteur ISC absent" 'ISC 0/1'
[ "$(rc_of archiver-le-run)" = 0 ] || ko "3 archive en échec"
public_has "3 état de l'archive absent" 'statut=archive · fichiers=[0-9]+ · masquages=0'
[ "$(rc_of porte-sortie-brute)" != 0 ] || ko "3 des tests rouges doivent refuser le verdict"
archive
must_have 3 FUITE-rapport FUITE-stdout FUITE-stderr FUITE-texte-ses_enfant FUITE-fin-de-texte FUITE-commande \
  FUITE-sortie-outil FUITE-tests FUITE-agent FUITE-journal-interne
grep -rqF jeton-factice "$S/arc" && ko "3 jeton dans l'archive"
ok "verify : verdict et compteurs publics, tout le reste dans l'archive privée"

# --- 4. rapport mal formé, puis panne de tous les modèles ---
drop; scenario bavard true Silas verify true
nothing_public "4 rapport mal formé"
public_has "4 verdict absent non signalé" 'verdict=absent'
archive; must_have 4 FUITE-premiere-ligne
drop; scenario panne true Silas verify true
nothing_public "4 panne"
[ "$(rc_of statut-final)" = 1 ] || ko "4 une panne doit rester rouge"
archive; must_have 4 FUITE-stderr FUITE-journal-interne
ok "rapport mal formé et panne : muets en public, archivés"

# --- 4 bis. le rapport retenu est celui du modèle qui l'a écrit, et il clôt le travail ---
modele() { sed -n "$1p" < <(bash "$T/tools/opencode/quota.sh" list "$T/tools/models.txt"); }
drop; scenario rapport-puis-quota true Silas verify true
[ "$(cat "$T/essais")" = 1 ] || ko "4 bis un rapport valide doit clore le travail ($(cat "$T/essais") modèles lancés)"
public_has "4 bis modèle du rapport" "modele=$(modele 1) · statut=ok"
grep -q "raison=quota" "$S/public.log" && ko "4 bis aucune bascule après un rapport valide"
public_has "4 bis reste de l'agent non signalé" 'tentative=1 · residus=[1-9]'
nothing_public "4 bis"
a=$(cat "$T/fond"); sleep 0.5; [ "$a" = "$(cat "$T/fond")" ] || ko "4 bis la boucle de l'agent tourne encore"
[ "$(stat -c %Y "$T/fond")" -le "$(stat -c %Y "$S/rt/private-logs/tests-bruts.log")" ] \
  || ko "4 bis la boucle de l'agent a chevauché les tests"
drop; scenario reste true Silas verify true
[ "$(cat "$T/essais")" = 2 ] || ko "4 bis un rapport non conforme ne clôt pas le travail"
[ "$(rc_of statut-final)" = 1 ] || ko "4 bis le rapport d'une tentative précédente a été repris"
grep -q "agent=Silas · modele=$(modele 2) · statut=ok" "$S/public.log" \
  && ko "4 bis un modèle muet est crédité du rapport d'un autre"
archive; must_have "4 bis" FUITE-brouillon
[ ! -e "$(echo "$S"/arc/.fullrun/logs/*/internal)/rapport.md" ] || ko "4 bis rapport périmé archivé comme final"
drop; scenario relais true Silas verify true
public_has "4 bis modèle du relais" "agent=Silas · modele=$(modele 2) · statut=ok"
archive; must_have "4 bis" FUITE-brouillon FUITE-rapport
grep -q FUITE-brouillon "$S"/arc/.fullrun/logs/*/internal/rapport.md && ko "4 bis rapport d'une autre tentative"
ok "un rapport valide clôt le travail, chaque rapport reste à son modèle, aucun reste pendant les tests"

# --- 5. build avec commits, puis cible non privée ---
drop; scenario build true Engineer build false
nothing_public "5 build"
public_has "5 nombre de commits absent" 'commits=1'
git --git-dir="$R" log -5 --format=%s feat | grep -c FUITE-commit >/dev/null || ko "5 le travail doit être poussé"
archive; must_have 5 FUITE-rapport
drop; scenario pass false Silas verify true
nothing_public "5 cible non privée"
public_has "5 cause du chiffrement absente" 'statut=chiffre · raison=depot-non-prive · fichiers=[0-9]+'
archive
grep -rq FUITE "$S/arc" && ko "5 archive en clair dans un dépôt non privé"
enc=$(find "$S/arc" -name '*.age' | head -1)
[ -n "$enc" ] || ko "5 archive chiffrée absente"
# En-tête lisible sans clé (relu par sign-max-close.sh) : champs du verdict, rien d'autre.
tete=$(find "$S/arc" -name RUN.txt | head -1)
[ -n "$tete" ] || ko "5 en-tête du run absent"
grep -vqE '^(run|agent|etape|feature|branche|isa|statut|verdict|sha)=' "$tete" && ko "5 champ inattendu dans l'en-tête du run"
grep -qxiE 'verdict=pass' "$tete" || ko "5 verdict absent de l'en-tête du run"
age -d -i "$T/age.key" "$enc" | tar -xzO 2>/dev/null | grep -c FUITE-rapport >/dev/null || ko "5 archive chiffrée illisible"
while read -r ref; do
  git --git-dir="$R" grep -qE 'FUITE-(rapport|tests|std)' "$ref" 2>/dev/null && ko "5 contenu en clair sur $ref"
done < <(git --git-dir="$R" for-each-ref --format='%(refname)' refs/heads/verify refs/heads/fullrun-logs)
ok "build poussé ; cible non privée : archive chiffrée seulement"

# --- 5 bis. dépôt privé, une ligne signalée par gitleaks : elle seule disparaît ---
S="$T/s5b"; mkdir -p "$S/src" "$S/ws"; WS="$S/ws"; : > "$S/summary.log"; : > "$S/output.log"
archiver() { # <tentative> <dossier d'outils> [options] : écrit $out, remplit $S/arc
  local n="$1" tools="$2"; shift 2
  out=$(printf x | bash "$T/tools/opencode/archive-private.sh" --repo cible --job essai --run 77 \
    --attempt "$n" --tools "$tools" --private true --source "src=$S/src" "$@" 2>"$S/err") \
    || ko "5 bis archive : $(cat "$S/err")"
  rm -rf "$S/arc"; mkdir -p "$S/arc"
  git --git-dir="$R" archive "fullrun-logs/essai-77-internal-a$n" | tar -x -C "$S/arc" \
    || ko "5 bis branche de relance absente"
}
secret=$(fake_glpat)
# Le second secret est loin dans un gros fichier : le numéro de ligne doit rester juste.
{ echo FUITE-avant; echo "token = \"$secret\""; echo FUITE-apres; } > "$S/src/a.log"
{ seq 40000; echo "token = \"$secret\""; echo FUITE-fin; } > "$S/src/gros.log"
echo FUITE-intact > "$S/src/b.log"
archiver 2 "$T/tools"
[ "$out" = "archive=clair fichiers=3 masquages=2 cause=aucune" ] || ko "5 bis sortie : $out"
grep -rqF "$secret" "$S/arc" && ko "5 bis secret en clair"
must_have "5 bis" FUITE-avant FUITE-apres FUITE-fin FUITE-intact 'gitlab-pat src/a.log:2' 'gitlab-pat src/gros.log:40001'
man=$(find "$S/arc" -name MANIFESTE.txt)
( cd "$(dirname "$man")" && grep -E '^[0-9a-f]{64} ' MANIFESTE.txt | sha256sum -c --quiet ) || ko "5 bis empreintes fausses après masquage"
ok "alerte sur une ligne : ligne masquée et citée, le reste lisible"

# --- 5 ter. gitleaks encore rouge, en panne ou absent : chiffré, cause lisible, clé suffisante ---
n=3
for cas in "42 secret-probable" "3 gitleaks-panne" "- gitleaks-absent"; do
  read -r code cause <<<"$cas"
  o="$T/outils-$n"; cp -a "$T/tools" "$o"; rm -f "$o/opencode/gitleaks"
  if [ "$code" != - ]; then
    printf '#!/bin/sh\nexit %s\n' "$code" > "$o/opencode/gitleaks"; chmod 0755 "$o/opencode/gitleaks"
  fi
  archiver "$n" "$o"
  [ "$out" = "archive=chiffre fichiers=3 masquages=0 cause=$cause" ] || ko "5 ter $cause : $out"
  grep -rq FUITE "$S/arc" && ko "5 ter $cause : contenu en clair"
  must_have "5 ter" "cause=$cause"
  age -d -i "$T/age.key" "$(find "$S/arc" -name '*.age')" | tar -xzO | grep -c FUITE-intact >/dev/null \
    || ko "5 ter $cause : archive indéchiffrable avec la clé du destinataire"
  n=$((n + 1))
done
ok "contrôle rouge, en panne ou absent : chiffré, cause notée, déchiffrable"

# Le destinataire du dépôt est une clé publique valide ; aucune clé privée n'est suivie.
( unset OC_LOG_RECIPIENT; echo x | age -r "$(tr -d ' \t\r\n' < "$here/log-recipient.txt")" >/dev/null 2>&1 ) \
  || ko "destinataire age invalide"
grep -rIqE 'AGE-SECRET-KEY-1[0-9A-Z]{50,}' "$root" --exclude-dir=.git && ko "clé privée age dans le dépôt"
ok "destinataire age valide, aucune clé privée"

# --- 6. archive impossible : run rouge, toujours muet ---
drop; mv "$R" "$T/remotes/absent.git"
: > "$S/public.log"
run_step archiver-le-run
[ "$(rc_of archiver-le-run | tail -1)" != 0 ] || ko "6 une archive perdue doit rougir le run"
nothing_public "6 archive impossible"
ok "archive impossible : run rouge"
export PATH="$ORIG_PATH"

# --- 7. toute étape d'un workflow est privée, ou relue et figée par empreinte ---
if [ -z "${PUBLIC_TEST_WORKFLOWS:-}" ]; then
  python3 "$here/public-steps.py" check || ko "7 étape publique non relue (voir opencode/public-steps.py)"
  ok "aucune étape publique hors de la liste relue"
fi
echo "PASS public-output : rien de privé dans les journaux publics"
