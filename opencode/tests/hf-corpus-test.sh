#!/usr/bin/env bash
# Corpus HF privé générique dans la chaîne isa-pipeline.
#   opencode/tests/hf-corpus-test.sh
#
# Couvre :
#   1. généricité : aucun nom de produit ni de dataset dans les workflows de la chaîne ;
#   2. propagation de hf_corpus + corpus_repo sur toute la chaîne (y compris le re-dispatch) ;
#   3. isolation de HF_TOKEN : absent de l'environnement de l'agent par défaut ;
#   4. comportement de hf-corpus.sh (échecs propres, plafond, assainissement, aucun secret affiché) ;
#   5. défaut inchangé : sans hf_corpus, aucun argument de corpus au dispatch.
# shellcheck disable=SC2016  # motifs littéraux recherchés dans les scripts, aucune expansion voulue
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"
set +e -u -o pipefail

root=$(cd "$here/.." && pwd)
wfd="$root/.github/workflows"
script="$here/hf-corpus.sh"
adv="$here/isa-pipeline-advance.sh"
[ -f "$script" ] || ko "hf-corpus.sh introuvable"

chain=(_agent-run _next isa-pipeline fr-fullrun fr-build-parallel fr-build-feature fr-verify-parallel fr-max-parallel fr-close-max
  fr-build-aditi-ui fr-build-engineer fr-build-anvil fr-build-forge-code
  fr-verify-code-review fr-verify-forge-audit fr-verify-silas)

# --- 1. généricité -----------------------------------------------------------
for f in "${chain[@]}"; do
  [ -f "$wfd/$f.yml" ] || ko "workflow introuvable : $f.yml"
  if grep -qiE 'antenly|galass' "$wfd/$f.yml"; then
    ko "nom de produit en dur dans $f.yml"
  fi
done
ok "chaîne : 0 nom de produit dans ${#chain[@]} workflows"
if grep -rqi 'antenly-corpus' "$wfd"; then ko "nom de dataset en dur dans .github/workflows"; fi
ok "aucun nom de dataset en dur dans .github/workflows"
if grep -qiE 'antenly|galass' "$script"; then ko "nom de produit dans hf-corpus.sh"; fi
ok "hf-corpus.sh générique"

# --- 2. propagation ------------------------------------------------------------
for f in "${chain[@]}"; do
  grep -q '^      hf_corpus:' "$wfd/$f.yml" || ko "$f.yml : entrée hf_corpus absente"
  grep -q '^      corpus_repo:' "$wfd/$f.yml" || ko "$f.yml : entrée corpus_repo absente"
done
ok "hf_corpus + corpus_repo déclarés dans toute la chaîne"
# Chaque appel d'un workflow enfant de la chaîne transmet les deux entrées.
python3 -I - "$wfd" <<'PY' || ko "propagation incomplète (voir ci-dessus)"
import re
import sys

wfd = sys.argv[1]
leaves = ["fr-build-aditi-ui", "fr-build-engineer", "fr-build-anvil", "fr-build-forge-code",
          "fr-verify-code-review", "fr-verify-forge-audit", "fr-verify-silas"]
parents = ["isa-pipeline", "fr-fullrun", "fr-build-parallel", "fr-build-feature",
           "fr-verify-parallel", "fr-max-parallel", "fr-close-max"] + leaves
children = {"_agent-run.yml", "_next.yml", "fr-build-feature.yml", "fr-build-parallel.yml",
            "fr-verify-parallel.yml", "fr-max-parallel.yml", "fr-close-max.yml"} | {x + ".yml" for x in leaves}
bad = 0
calls = 0
for f in parents:
    text = open(f"{wfd}/{f}.yml", encoding="utf-8").read()
    for blk in re.split(r"(?m)^(?=  [A-Za-z0-9_-]+:\n)", text):
        m = re.search(r"^    uses: \./\.github/workflows/([A-Za-z0-9_.-]+)\n", blk, flags=re.M)
        if not m or m.group(1) not in children:
            continue
        if f == "isa-pipeline" and m.group(1) in {"_agent-run.yml", "fr-build-feature.yml", "fr-close-max.yml"}:
            continue
        # Les plans (vera, serena) n'utilisent pas l'audio : non appelés avec le corpus.
        if f == "fr-fullrun" and m.group(1) in {"fr-plan-vera.yml", "fr-plan-serena.yml"}:
            continue
        calls += 1
        for want in ("hf_corpus: ${{ inputs.hf_corpus }}", "corpus_repo: ${{ inputs.corpus_repo }}"):
            if want not in blk:
                bad += 1
                print(f"FAIL {f}.yml : appel de {m.group(1)} sans « {want} »", file=sys.stderr)
if calls < 40:
    bad += 1
    print(f"FAIL seulement {calls} appels vérifiés", file=sys.stderr)
sys.exit(1 if bad else 0)
PY
ok "tous les appels de la chaîne transmettent hf_corpus + corpus_repo"
grep -q 'hf-corpus' "$wfd/isa-pipeline.yml" || grep -q -- '--hf-corpus' "$wfd/isa-pipeline.yml" \
  || ko "isa-pipeline.yml : le re-dispatch ne transmet pas --hf-corpus"
grep -q -- '--corpus-repo' "$wfd/isa-pipeline.yml" || ko "isa-pipeline.yml : --corpus-repo absent du re-dispatch"
ok "le re-dispatch (advance) reçoit hf_corpus + corpus_repo"

# Reprises : chaque re-dispatch (fr-fullrun, retries BLOCK, _next) porte le corpus s'il est renseigné.
for f in fr-fullrun fr-verify-parallel fr-max-parallel; do
  grep -q 'hf_corpus="$IN_HF_CORPUS"' "$wfd/$f.yml" || ko "$f.yml : la reprise ne transmet pas hf_corpus"
  grep -q 'corpus_repo="$IN_CORPUS_REPO"' "$wfd/$f.yml" || ko "$f.yml : la reprise ne transmet pas corpus_repo"
  grep -q 'if \[ -n "${IN_HF_CORPUS:-}" \]' "$wfd/$f.yml" || ko "$f.yml : transmission du corpus non conditionnelle"
done
ok "reprises (fr-fullrun, retries verify/max) : corpus transmis seulement si renseigné"
if ! grep -q 'wf_declares hf_corpus' "$wfd/_next.yml" || ! grep -q 'wf_declares corpus_repo' "$wfd/_next.yml"; then
  ko "_next.yml : transmission sans garde wf_declares (422 possible)"
fi
grep -q 'declares_hf" -eq 1 \] && \[ -n "${IN_HF_CORPUS' "$wfd/_next.yml" || ko "_next.yml : hf_corpus non gardé"
ok "_next : corpus transmis seulement si le lien suivant le déclare et s'il est renseigné"

# --- 3. isolation de HF_TOKEN -----------------------------------------------
ar="$wfd/_agent-run.yml"
grep -q "expose_hf_token" "$ar" || ko "expose_hf_token absent de _agent-run.yml"
grep -qE 'HF_TOKEN: \$\{\{ inputs\.expose_hf_token && secrets\.HF_TOKEN' "$ar" \
  || ko "HF_TOKEN de l'agent n'est pas gardé par expose_hf_token"
# Le défaut de expose_hf_token est false.
awk '/^      expose_hf_token:/{p=1;next} p&&/^      [a-z_]+:/{exit} p&&/default:/{print $2}' "$ar" | grep -qx false \
  || ko "expose_hf_token : défaut != false"
ok "HF_TOKEN gardé par expose_hf_token (défaut false)"
# Aucune autre forme de passage du secret à l'agent (hors étapes dédiées au téléchargement).
n=$(grep -c 'secrets\.HF_TOKEN' "$ar")
[ "$n" -le 4 ] || ko "secrets.HF_TOKEN référencé $n fois (attendu : check, fetch, fetch tests bruts, env agent gardé)"
ok "secrets.HF_TOKEN référencé $n fois (étapes check, fetch, tests bruts, env gardé)"
# Le téléchargement a lieu avant l'agent.
l_fetch=$(grep -n 'id: corpus' "$ar" | head -1 | cut -d: -f1)
l_agent=$(grep -n 'Exécuter opencode' "$ar" | head -1 | cut -d: -f1)
[ -n "$l_fetch" ] && [ -n "$l_agent" ] && [ "$l_fetch" -lt "$l_agent" ] \
  || ko "l'étape de téléchargement n'est pas avant « Exécuter opencode »"
ok "téléchargement du corpus avant l'agent"

# --- 4. hf-corpus.sh ---------------------------------------------------------
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/root"
tok=$(fake_ghp)
fakemods="$tmp/fakemods/huggingface_hub"
mkdir -p "$fakemods"
cat >"$fakemods/__init__.py" <<'PY'
import os
from pathlib import Path


def hf_hub_download(repo_id, repo_type, filename, local_dir, token):
    assert repo_type == "dataset" and token
    p = Path(local_dir) / filename
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(b"x" * 10)
    return str(p)
PY
cat >"$tmp/py" <<EOF
#!/usr/bin/env bash
PYTHONPATH="$tmp/fakemods" exec python3 "\$@"
EOF
chmod +x "$tmp/py"

run() { # run <env...> -- <args>
  env -i PATH="$PATH" HOME="$tmp" "$@"
}

out=$(run bash "$script" check 2>&1) && ko "check sans corpus_repo accepté"
echo "$out" | grep -q "corpus_repo vide" || ko "message corpus_repo vide absent"
ok "check : échec propre si corpus_repo vide"

out=$(run CORPUS_REPO=own/ds bash "$script" check 2>&1) && ko "check sans HF_TOKEN accepté"
echo "$out" | grep -q "HF_TOKEN absent" || ko "message HF_TOKEN absent manquant"
ok "check : échec propre si HF_TOKEN absent"

out=$(run CORPUS_REPO='bad repo' HF_TOKEN="$tok" bash "$script" check 2>&1) && ko "corpus_repo invalide accepté"
ok "check : corpus_repo mal formé refusé"

run CORPUS_REPO=own/ds HF_TOKEN="$tok" HF_CORPUS_LIST=lists/a.txt bash "$script" check >/dev/null 2>&1 \
  || ko "check valide refusé"
ok "check : entrées valides acceptées"

for bad in '../x.txt' '/etc/passwd' 'a b.txt' 'a/../b.txt'; do
  run CORPUS_REPO=own/ds HF_TOKEN="$tok" HF_CORPUS_LIST="$bad" bash "$script" check >/dev/null 2>&1 \
    && ko "chemin de liste dangereux accepté : $bad"
done
ok "check : chemins de liste dangereux refusés (.., absolu, espace)"

mkdir -p "$tmp/root/lists"
printf 'a/one.opus\n\na/one.opus\nb/two.opus\n' >"$tmp/root/lists/ok.txt"
printf 'a/one.opus\n../evil\n' >"$tmp/root/lists/dots.txt"
printf '/abs/path\n' >"$tmp/root/lists/abs.txt"
: >"$tmp/root/lists/empty.txt"

out=$(run CORPUS_REPO=own/ds HF_TOKEN="$tok" HF_CORPUS_PYTHON="$tmp/py" \
  bash "$script" fetch "$tmp/root" lists/ok.txt "$tmp/dest" 2>&1) || ko "fetch nominal échoué : $out"
echo "$out" | grep -q "Corpus HF prêt : 2 fichier(s), 20 octets" || ko "résumé inattendu : $out"
[ -f "$tmp/dest/a/one.opus" ] && [ -f "$tmp/dest/b/two.opus" ] || ko "fichiers absents de la destination"
ok "fetch : 2 fichiers (doublon retiré), résumé sans nom de fichier"
if echo "$out" | grep -qE 'one\.opus|two\.opus'; then ko "nom de fichier affiché"; fi
if echo "$out" | grep -qF "$tok"; then ko "jeton affiché"; fi
ls "$tmp"/dest.* >/dev/null 2>&1 && ko "fichiers temporaires laissés (liste/log/résumé)"
ok "fetch : aucun nom de fichier, aucun jeton, aucun résidu"

for f in dots abs empty; do
  out=$(run CORPUS_REPO=own/ds HF_TOKEN="$tok" HF_CORPUS_PYTHON="$tmp/py" \
    bash "$script" fetch "$tmp/root" "lists/$f.txt" "$tmp/d_$f" 2>&1) && ko "liste $f acceptée"
  if echo "$out" | grep -qF "$tok"; then ko "jeton affiché ($f)"; fi
done
ok "fetch : listes avec .., absolue ou vide refusées"

seq 1 5 | sed 's#^#f/#; s#$#.opus#' >"$tmp/root/lists/many.txt"
out=$(run CORPUS_REPO=own/ds HF_TOKEN="$tok" HF_CORPUS_MAX_FILES=3 HF_CORPUS_PYTHON="$tmp/py" \
  bash "$script" fetch "$tmp/root" lists/many.txt "$tmp/d_many" 2>&1) && ko "plafond non appliqué"
echo "$out" | grep -q "plafond 3" || ko "message de plafond absent"
ok "fetch : plafond de fichiers appliqué"

# Plafond par défaut = 400.
grep -q 'HF_CORPUS_MAX_FILES:-400' "$script" || ko "plafond par défaut != 400"
ok "plafond par défaut : 400"

ln -s /etc "$tmp/root/lists/link" 2>/dev/null
printf 'x\n' >"$tmp/outside.txt"
ln -s "$tmp/outside.txt" "$tmp/root/lists/esc.txt"
out=$(run CORPUS_REPO=own/ds HF_TOKEN="$tok" HF_CORPUS_PYTHON="$tmp/py" \
  bash "$script" fetch "$tmp/root" lists/esc.txt "$tmp/d_esc" 2>&1) && ko "lien symbolique hors dépôt accepté"
ok "fetch : liste hors du dépôt (symlink) refusée"

# --- 5. défaut inchangé --------------------------------------------------------
# Sans hf_corpus / corpus_repo, le dispatch ne porte aucun argument de corpus.
grep -q 'if \[ -n "\$hf_corpus" \]' "$adv" || ko "advance : hf_corpus non conditionnel"
grep -q 'if \[ -n "\$corpus_repo" \]' "$adv" || ko "advance : corpus_repo non conditionnel"
ok "advance : -f hf_corpus / corpus_repo seulement si renseignés"
grep -qE "if: \\$\{\{ inputs\.hf_corpus != ''" "$ar" || ko "étapes corpus non conditionnelles"
ok "_agent-run : étapes corpus conditionnées à hf_corpus"

echo "hf-corpus-test : OK"
