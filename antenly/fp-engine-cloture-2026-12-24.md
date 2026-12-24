# Moteur d'empreintes : clôture de l'ISA et suppression du plan (accord explicite de Papa, 2026-12-24, option A)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `b00c1a3c8e293073762296f9cf9d0d59e57e8484`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie pas le script à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "5c88e4259bdabb1554701a1d9f583af0d78efbf8b436d134d5769fa125aa9228  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : cocher ou décocher une ISC, modifier ou supprimer un fichier autrement que par ce script, éditer l'ISA autrement que par
ce script, lancer un build, un test ou une revue, écrire le carry, réécrire l'historique, pousser, merger, afficher un secret.
Si la commande s'arrête, ne corrige rien et ne contourne rien : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris `{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
ISA=MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md
DOS=$(dirname "$ISA")
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
OUT=$(dirname "${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}")
T="bun $OUT/ISATool.ts"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
[ -s "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" ] || stop "clé absente"
controle() { LIFEOS_TOOLS="$OUT" ISA_ABS="$PWD/$ISA" bun -e 'const d=process.env.LIFEOS_TOOLS,i=process.env.ISA_ABS;const c=await import(d+"/FullRunCarry.ts"),m=await import(d+"/FullRunBuildGuard.ts");const t=await Bun.file(i).text();const g=m.buildGuard(i,t,m.checkedIscIds(t));const r=c.proveStart(i,6,{featureId:"F0"});const s=Object.keys(r.steps).join(",");const f=c.fingerprintOfIsaFile(i).slice(0,16);console.log("signatures prouvées avec la clé officielle :",s,"| plan",f,"| garde",JSON.stringify(g));process.exit(g.ok&&r.start===6&&s==="1,2,3,4,5"&&f==="1f91e0bfe1a2b725"?0:1)'; }
[ "$(git rev-parse HEAD)" = b00c1a3c8e293073762296f9cf9d0d59e57e8484 ] || stop "tête inattendue"
PLAN=MEMORY/WORK/2026-11-02-fingerprint-engine/PLAN-SERENA-2026-12-21.md
AUTRES=$(git ls-files | grep -vxF -e "$PLAN" -e "$ISA" | xargs -d '\n' sha256sum | sha256sum)
trap 'git reset -q; git checkout -q HEAD -- "$DOS"; echo "ÉCHEC, dossier restauré"' ERR
$T verify "$ISA"
controle
CASES=$(grep -E '^- \[[ x]\] ' "$ISA" | sha256sum)
[ "$(grep -cF -- "\`$PLAN\`" "$ISA")" = 1 ]
$T replace "$ISA" --old "\`$PLAN\`" --new "\`$PLAN\` (supprimé avant le merge de la PR 101, à relire dans l'historique de cette PR au commit b00c1a3)"
$T append "$ISA" --section "Decisions" --text "- 2026-12-24 (décision Papa, option A) : ISA close sans la signature 6. L'étape 6 (max) n'est pas signée dans fullrun-carry.json parce qu'aucun workflow lifeos-ci ne pose encore cette signature ; la porte officielle de clôture l'exige, l'exception est donc assumée et ne vaut pas signature. Max a bien rendu PASS sans point bloquant, sur F0 (https://github.com/LordThiouk/lifeos-ci/actions/runs/51663826775) et en global (https://github.com/LordThiouk/lifeos-ci/actions/runs/51675914199). Signatures 1 à 5 valides à la clôture. ISC-12 reste ouverte, reportée en phase 2."
$T set "$ISA" --field phase --value complete
git rm -q -- "$PLAN"
$T verify "$ISA"
controle
[ "$(grep -E '^- \[[ x]\] ' "$ISA" | sha256sum)" = "$CASES" ]
grep -qx 'phase: complete' "$ISA"
grep -qx 'progress: 22/23' "$ISA"
git add -- "$ISA"
[ "$(git diff --cached --name-status | tr '\t' ' ' | sort)" = "$(printf 'D %s\nM %s' "$PLAN" "$ISA" | sort)" ]
[ "$(git diff --cached --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "5 4" ]
[ "$(git ls-files | grep -vxF -e "$PLAN" -e "$ISA" | xargs -d '\n' sha256sum | sha256sum)" = "$AUTRES" ]
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fp-engine): clôture, phase complete sans signature 6 (décision Papa 2026-12-24, option A)"
trap - ERR
git show --stat --format='%h %s' HEAD
ls "$DOS"
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#
