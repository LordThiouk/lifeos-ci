# Moteur d'empreintes : contrôle en lecture seule après la clôture (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue : le commit de clôture, dont le parent est `b00c1a3`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie pas le script à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "0311873117f2858a0400976f785899cc9a40b29526f1247a4215609267304cce  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : cocher ou décocher une ISC, modifier un fichier, committer, éditer l'ISA autrement que par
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
[ "$(git log -1 --format=%s)" = "isa(fp-engine): clôture, phase complete sans signature 6 (décision Papa 2026-12-24, option A)" ] || stop "tête inattendue"
[ "$(git rev-parse HEAD~1)" = b00c1a3c8e293073762296f9cf9d0d59e57e8484 ] || stop "parent inattendu"
trap 'echo "ÉCHEC du contrôle"' ERR
git log -1 --format='tête %H'
$T verify "$ISA"
grep -E '^(phase|progress):' "$ISA"
controle
M=${MECH:-/opt/lifeos-ci-tools/opencode/verify-mech-checks.sh}
git rev-parse --short origin/main
bash "$M" --repo . --isa "$PWD/$ISA" --base origin/main --out /tmp/mech.md --json /tmp/mech.json > /tmp/mech.log
grep -E 'Preuves|Secrets' /tmp/mech.log
grep -q 'Preuves : \*\*PASS\*\*' /tmp/mech.log
git merge-tree --write-tree HEAD origin/main > /tmp/mt.log && echo "aucun conflit avec main"
echo "fichiers restants :"; ls "$DOS"
[ "$(ls "$DOS" | tr '\n' ' ')" = "ISA.md fullrun-carry.json " ]
test -f data/annotation/isc2-rebroadcasts/confirmed-2026-12-23.json
test -f data/annotation/review-750/hf-files.txt
[ -z "$(git status --porcelain)" ]
trap - ERR
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#
