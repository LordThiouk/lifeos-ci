#!/usr/bin/env bash
# sign-max-close.sh de bout en bout : vrai dépôt git, vrai LifeOS, vraies signatures, clé jetable.
# Chaque refus part du même dossier valide, où une seule chose est cassée ; il doit donner la bonne
# raison et laisser le fichier de signatures intact.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
oc="$here/.."
script="$oc/sign-max-close.sh"
wf="$oc/../.github/workflows/fr-sign-close.yml"
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; }

# Généricité : ni dépôt cible, ni ISA, ni critère nommé dans ce qui signe.
# shellcheck source=../../targets/allowed-repos.sh
repos=$(bash "$oc/../targets/allowed-repos.sh" list | grep -vx 'lifeos\|lifeos-ci' | paste -sd'|')
for f in "$script" "$oc/sign-max-close.mjs" "$wf"; do
  if grep -nEi "$repos|MEMORY/WORK|\b(ISC|ANTI)-[0-9]" "$f"; then fail "nom propre à un projet dans $f"; fi
done
ok "aucun nom de projet, de dossier ou de critère en dur"

lifeos="${LIFEOS_SIGN_DIR:-}"
if [ ! -f "$lifeos/LIFEOS/TOOLS/FullRunSignBuild.ts" ] || ! command -v bun >/dev/null 2>&1; then
  [ "${OC_REQUIRE_SIGN_E2E:-0}" != 1 ] || fail "LIFEOS_SIGN_DIR ou bun absent alors que le test est exigé"
  echo "SKIP: LIFEOS_SIGN_DIR absent, signatures non testées"
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" LIFEOS_TOOLS="$lifeos/LIFEOS/TOOLS"
mkdir -p "$HOME/.claude/LIFEOS/MEMORY/STATE"
printf 'ab%.0s' $(seq 32) > "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key"
export GIT_CONFIG_GLOBAL="$tmp/gitconfig"
git config --global user.name test
git config --global user.email test@example.invalid
git config --global init.defaultBranch main

repo=demo branch=isa/demo isa=plans/demo/ISA.md run=4242
base="$tmp/base"
mkdir -p "$base/plans/demo" "$base/src"
cd "$base"
git init -q
echo 'v1' > src/a.txt
echo 'v1' > src/b.txt
cat > "$isa" <<'ISA'
---
task: demo
phase: climbing
progress: 0/4
---
# Démo
## Problem
Le calcul est faux.

## Vision
Un calcul juste.

## Out of Scope
Le déploiement.

## Constraints
Aucun secret en clair.

## Goal
Rendre le calcul juste.

## Claims
- [ ] ANTI-1: Anti: ne jamais affaiblir une porte

## Test Strategy
- outil : lecture de src/a.txt et src/b.txt

## Features
### F1 · Calcul
- [ ] ISC-1: src/a.txt contient le bon résultat

### F2 · Rendu
- [ ] ISC-2: src/b.txt contient le bon rendu
- [ ] ISC-3: le rendu est accepté [scope:human — accord du propriétaire]

## Not yet specified

## Decisions
- note libre

## Verification
ISA
git add -A
git commit -qm code
git checkout -qb "$branch"
isatool() { bun "$LIFEOS_TOOLS/ISATool.ts" "$@" >/dev/null; }
signer() { bun "$LIFEOS_TOOLS/FullRunSignBuild.ts" --isa "$isa" "$@" >/dev/null; }
isatool adopt "$isa"
code=$(git rev-parse --short HEAD)
isatool tick "$isa" --isc ISC-1 --evidence "lecture de src/a.txt : v1, code 0 [@$code]"
isatool tick "$isa" --isc ISC-2 --evidence "lecture de src/b.txt : v1, code 0 [@$code]"
isatool tick "$isa" --isc ANTI-1 --evidence "aucune porte modifiée, relu dans le diff [@$code]"
# Une case cochée par un humain : LifeOS ne la contrôle qu'avec la clé dans l'environnement.
cle() { ISA_STAMP_KEY=$(cat "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key") "$@"; }
cle isatool human-tick "$isa" --isc ISC-3 --evidence "rendu relu et accepté par le propriétaire" --by Proprio
git commit -qam isa
cat > "$tmp/plan.mjs" <<'JS'
const c = await import(process.env.LIFEOS_TOOLS + "/FullRunCarry.ts");
const isa = process.argv[2], fp = c.fingerprintOfIsaFile(isa), sha = c.repoHead(isa);
const s = { status: "pass", at: new Date().toISOString(), fp, sha };
if (!c.exportCarry(isa, { 1: s, 2: s, 3: s })) process.exit(1);
JS
cle bun "$tmp/plan.mjs" "$PWD/$isa"
cle signer --step 4
cle signer --step 5 --feature F1 --agents code-reviewer,forge,silas
cle signer --step 5 --feature F2 --agents code-reviewer,forge,silas
unset ISA_STAMP_KEY # la porte doit fournir la clé elle-même, comme en production
git add -A
git commit -qm carry
carry=plans/demo/fullrun-carry.json

# Preuves valides : un PASS par feature, un Max global sur le commit exact.
verdict() { # <dossier> <feature> <verdict>
  mkdir -p "$1/$2"
  local h
  h=$(bash "$oc/isa-features.sh" hash "$isa" --feature "$2" --repo "$PWD")
  bash "$oc/verify-verdict.sh" put --cache-dir "$1/$2" --isa "/x/target/$isa" --feature "$2" --role max \
    --files-hash "$h" --verdict "$3" --sha "$(git rev-parse HEAD)" >/dev/null
}
manifest() { # <fichier> <sha> [verdict] [feature] [isa]
  mkdir -p "$(dirname "$1")"
  printf 'job=j\nrun=%s\nagent=max\nsous_agent=Max\netape=6\nphase=verify\nfeature=%s\nbranche=%s\nisa=%s\nstatut=ok\nverdict=%s\nmodele=m\nsha=%s\n\nabc  ./rapport.md\nverdict=pass\n' \
    "$run" "${4-}" "$branch" "${5-$isa}" "${3-pass}" "$2" > "$1"
}
runjson() { # <fichier> [conclusion] [branche] [titre]
  jq -n --argjson id "$run" --arg c "${2-success}" --arg b "${3-main}" --arg t "${4-FullRun close-max j → $repo@$branch}" \
    '{id:$id,status:"completed",conclusion:$c,head_branch:$b,display_title:$t,run_attempt:1}' > "$1"
}
verdict "$tmp/preuves/verdicts" F1 PASS
verdict "$tmp/preuves/verdicts" F2 PASS
manifest "$tmp/preuves/archives/1/MANIFESTE.txt" "$(git rev-parse HEAD)"
runjson "$tmp/preuves/run.json"

# Un cas = une copie du dépôt et des preuves, puis une seule modification.
new() { rm -rf "$tmp/cas"; mkdir "$tmp/cas"; cp -a "$base" "$tmp/cas/repo"; cp -a "$tmp/preuves" "$tmp/cas/p"; cd "$tmp/cas/repo"; }
go() { # <étape>
  local a=()
  [ "$1" != 6 ] || a=(--run-json ../p/run.json --default-branch main --verdicts ../p/verdicts --archives ../p/archives)
  bash "$script" --step "$1" --repo-dir "$PWD" --repo "$repo" --branch "$branch" --isa "$isa" --lifeos "$lifeos" "${a[@]}" 2>&1
}
steps() { jq -r '.payload.steps | keys | join(",")' "$carry"; }
refused() { # <nom> <étape> <raison attendue>
  local out rc=0 avant
  avant=$(sha256sum "$carry")
  out=$(go "$2") || rc=$?
  [ "$rc" -eq 1 ] || fail "$1 : code $rc au lieu de 1 — $out"
  grep -qF "$3" <<<"$out" || fail "$1 : mauvaise raison — $out"
  [ "$avant" = "$(sha256sum "$carry")" ] || fail "$1 : signatures modifiées malgré le refus"
  ok "refusé, $1"
}

new
refused "étape 7 avant l'étape 6" 7 "étape 6 non signée"
out=$(go 6) || fail "cas passant étape 6 : $out"
[ "$(steps)" = 1,2,3,4,5,6 ] || fail "étapes signées : $(steps)"
[ "$(git status --porcelain)" = " M $carry" ] || fail "étape 6 : autre fichier modifié"
for s in 1 2 3 4 5; do
  [ "$(jq -cS ".payload.steps[\"$s\"]" "$carry")" = "$(git show "HEAD:$carry" | jq -cS ".payload.steps[\"$s\"]")" ] \
    || fail "étape $s réécrite"
done
ok "étape 6 signée, étapes 1 à 5 intactes"
git commit -qam s6
six=$(git rev-parse HEAD)
out=$(go 6) || fail "étape 6 rejouée : $out"
grep -q "déjà signée" <<<"$out" || fail "étape 6 rejouée : $out"
[ -z "$(git status --porcelain)" ] || fail "étape 6 rejouée : fichier modifié"
ok "étape 6 déjà signée : rien ne change"
cp -a "$tmp/cas/repo" "$tmp/six"
out=$(go 7) || fail "cas passant étape 7 : $out"
[ "$(steps)" = 1,2,3,4,5,6,7 ] || fail "étapes signées : $(steps)"
[ "$(git status --porcelain)" = " M $carry" ] || fail "étape 7 : autre fichier modifié"
grep -q '^phase: climbing' "$isa" || fail "phase modifiée par la signature"
ok "étape 7 signée, phase de l'ISA inchangée"

new; rm -rf ../p/verdicts/*; verdict ../p/verdicts F1+F2 PASS
out=$(go 6) || fail "PASS de groupe : $out"
ok "étape 6 signée avec un PASS qui couvre deux features"

# --- Étape 6 : un PASS manque ou ne vaut plus ---
new; rm -rf ../p/verdicts/F2
refused "PASS d'une feature absent" 6 "sans PASS de Max à jour : F2"
new; f=$(find ../p/verdicts/F2 -name '*.json'); jq '.files_hash="0"' "$f" > x && mv x "$f"
refused "PASS d'un autre contenu" 6 "sans PASS de Max à jour : F2"
new; f=$(find ../p/verdicts/F2 -name '*.json'); jq '.verdict="BLOCK"' "$f" > x && mv x "$f"
refused "feature refusée par Max" 6 "F2 : Max a refusé ce contenu"
new; f=$(find ../p/verdicts/F2 -name '*.json'); jq '.isa="/x/target/autre/ISA.md"' "$f" > x && mv x "$f"
refused "PASS d'une autre ISA au même nom de fichier" 6 "sans PASS de Max à jour : F2"
new; f=$(find ../p/verdicts/F2 -name '*.json'); jq '.role="silas"' "$f" > x && mv x "$f"
refused "PASS d'un autre rôle" 6 "sans PASS de Max à jour : F2"
new; f=$(find ../p/verdicts/F2 -name '*.json'); jq '.sha="1111111111111111111111111111111111111111"' "$f" > x && mv x "$f"
refused "PASS sur un commit hors de la branche" 6 "sans PASS de Max à jour : F2"

new; git checkout -q --detach; mkdir -p .fullrun; echo x > .fullrun/x.md; git add -A; git commit -qm voisin
voisin=$(git rev-parse HEAD); git checkout -q "$branch"
f=$(find ../p/verdicts/F2 -name '*.json'); jq --arg s "$voisin" '.sha=$s' "$f" > ../x && mv ../x "$f"
refused "PASS sur un commit d'une autre branche" 6 "sans PASS de Max à jour : F2"

# --- Étape 6 : Max global ---
new; rm -rf ../p/archives/1
refused "Max global absent" 6 "0 trouvé(s)"
new; manifest ../p/archives/1/MANIFESTE.txt "$(git rev-parse HEAD~1)"
refused "Max global sur un autre commit" 6 "autre commit"
new; mkdir -p .fullrun; echo note > .fullrun/note.md; git add -A; git commit -qm note
refused "branche avancée après Max global" 6 "autre commit"
new; echo v2 > src/c.txt; git add -A; git commit -qm code2
refused "code changé après les revues" 6 "étapes 1 à 5 non prouvées"
new; manifest ../p/archives/1/MANIFESTE.txt "$(git rev-parse HEAD)" fail
refused "Max global refusé" 6 "Max global sans PASS"
new; manifest ../p/archives/1/MANIFESTE.txt "$(git rev-parse HEAD)" pass F1
refused "Max d'une feature présenté comme global" 6 "0 trouvé(s)"
new; manifest ../p/archives/1/MANIFESTE.txt "$(git rev-parse HEAD)" pass "" autre/ISA.md
refused "Max global d'une autre ISA" 6 "autre ISA"
new; manifest ../p/archives/2/MANIFESTE.txt "$(git rev-parse HEAD)"
refused "deux Max globaux" 6 "2 trouvé(s)"
new; runjson ../p/run.json failure
refused "run en échec" 6 "non réussi"
new; runjson ../p/run.json success autre
refused "run lancé hors de la branche par défaut" 6 "non réussi, ou hors"
new; runjson ../p/run.json success main "FullRun close-max j → $repo@$branch-2"
refused "run d'une autre branche" 6 "ce run ne porte pas"
new; jq '.id=1' ../p/run.json > x && mv x ../p/run.json
refused "archive d'un autre run" 6 "archive d'un autre run"
new; mv ../p/archives/1/MANIFESTE.txt ../p/archives/1/RUN.txt
out=$(go 6) || fail "archive chiffrée, en-tête lisible : $out"
ok "étape 6 signée avec l'en-tête d'une archive chiffrée"

# --- État de l'ISA et des signatures ---
new; echo brouillon > reste.txt
refused "copie de travail modifiée" 6 "copie de travail modifiée"
new; sed -i 's/^### F/### G/' "$isa"; isatool adopt "$isa"; git commit -qam sans-feature
refused "ISA sans feature" 6 "aucune feature"
new; sed -i 's/Un calcul juste/Un calcul presque juste/' "$isa"; git commit -qam main-levee
refused "ISA modifiée à la main" 6 "empreinte de l'ISA invalide"
new; isatool untick "$isa" --isc ISC-2 --reason "relecture : le résultat ne correspond plus, à refaire"; git commit -qam untick
refused "case rouverte" 6 "cases ouvertes"
new; jq '.payload.steps["5"].at="2030-01-01T00:00:00Z"' "$carry" > x && mv x "$carry"; git commit -qam forge
refused "signature falsifiée" 6 "signature invalide"
new; sed -i 's/accepté par le propriétaire (par Proprio/accepté par un agent (par Proprio/' "$isa"; isatool adopt "$isa"; git commit -qam fausse-coche
grep -q 'accepté par un agent' "$isa" || fail "fausse coche non posée"
refused "coche humaine falsifiée" 6 "étapes 1 à 5 non prouvées"
new; printf 'cd%.0s' $(seq 32) > "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key"
refused "mauvaise clé" 6 "empreinte de l'ISA invalide"
printf 'ab%.0s' $(seq 32) > "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key"

# --- Étape 7, à partir d'une étape 6 signée ---
six() { new; rm -rf "$tmp/cas/repo"; cp -a "$tmp/six" "$tmp/cas/repo"; cd "$tmp/cas/repo"; [ "$(git rev-parse HEAD)" = "$six" ]; }
six; echo v2 > src/a.txt; git commit -qam code2
refused "étape 7, code changé après l'étape 6" 7 "étape 6 non signée"
six; echo v2 > src/a.txt; git commit -qam code2; isatool set "$isa" --field phase --value complete; git commit -qam phase
refused "étape 7, phase complete posée d'avance sur du code changé" 7 "étape 6 non signée"
six; isatool append "$isa" --section "Not yet specified" --text "- point encore flou"; git commit -qam flou
refused "étape 7, point encore flou dans l'ISA" 7 "complétude"
six; isatool untick "$isa" --isc ISC-1 --reason "relecture : le résultat ne correspond plus, à refaire"; git commit -qam untick
refused "étape 7, case rouverte" 7 "cases ouvertes"

cat > "$tmp/sans5.mjs" <<'JS'
const c = await import(process.env.LIFEOS_TOOLS + "/FullRunCarry.ts");
const isa = process.argv[2], steps = {};
for (const [id, r] of Object.entries(c.readAllSignedSteps(isa))) {
  if (id !== "5") steps[id] = { ...r, progressFp: r.progress_fp, progressById: r.progress_by_id };
}
if (!c.exportCarry(isa, steps)) process.exit(1);
JS
six; cle bun "$tmp/sans5.mjs" "$PWD/$isa"; git commit -qam sans-5
refused "étape 7, étape 5 jamais signée" 7 "étapes 1 à 6 non prouvées"

# --- Un outil de signature défaillant ne laisse rien derrière lui ---
vrai="$lifeos"; lifeos="$tmp/faux"
faux() { # <code de FullRunSignBuild.ts>
  rm -rf "$lifeos"; mkdir "$lifeos"
  cp -as "$(cd "$vrai" && pwd)/." "$lifeos/" 2>/dev/null || true
  rm -f "$lifeos/LIFEOS/TOOLS/FullRunSignBuild.ts"
  printf '%s\n' "$1" > "$lifeos/LIFEOS/TOOLS/FullRunSignBuild.ts"
}
faux 'import { writeFileSync } from "node:fs"; writeFileSync(process.cwd() + "/plans/demo/fullrun-carry.json", "{}"); process.exit(1);'
new; refused "outil de signature en échec" 6 "signature impossible"
faux 'process.exit(0);'
new; refused "outil de signature qui n'écrit rien" 6 "signature non relue"
faux 'import { spawnSync } from "node:child_process"; import { mkdirSync, writeFileSync } from "node:fs";
spawnSync("bun", ["'"$vrai"'/LIFEOS/TOOLS/FullRunSignBuild.ts", ...process.argv.slice(2)]);
mkdirSync("AUTRE", { recursive: true }); writeFileSync("AUTRE/x.txt", "x");'
new; sed -i 's#AUTRE#src#g' "$lifeos/LIFEOS/TOOLS/FullRunSignBuild.ts"
refused "outil de signature qui touche du code" 6 "la signature n'ouvre pas la clôture"
new; sed -i 's#"src#".fullrun#g' "$lifeos/LIFEOS/TOOLS/FullRunSignBuild.ts"
refused "outil de signature qui touche un autre fichier" 6 "un autre fichier a changé"
lifeos="$vrai"

# --- Câblage ---
grep -q 'github.actor == github.repository_owner' "$wf" || fail "workflow sans garde du propriétaire"
if grep -qE 'workflow_call|schedule:|push:$' "$wf"; then fail "workflow lançable sans décision manuelle"; fi
grep -qF 'sign-max-close.sh' "$wf" || fail "workflow sans la porte"
[ "$(grep -c 'FullRunSignBuild' "$wf")" -le 1 ] || fail "workflow qui signe sans la porte"
ok "workflow manuel, réservé au propriétaire"
echo "PASS sign-max-close-test"
