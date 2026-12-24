# Moteur d'empreintes : contrôle de main en lecture seule après le merge (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `67b326e6255b41f4fc6169eea8d5c9f7256d8714`. Le contrôle porte sur `main` après le merge.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie pas le script à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "e6b3e0ec19e472f6b9bb5101b9b000662fd4232c3001fb4c60bfc2bceb9b245d  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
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
MERGE=be72143e3a95bd895dfba084735136fd824c9760
[ "$(git rev-parse origin/main)" = "$MERGE" ] || stop "main a bougé : $(git rev-parse origin/main)"
[ "$(git rev-parse HEAD)" = 67b326e6255b41f4fc6169eea8d5c9f7256d8714 ] || stop "la branche a bougé"
ICI=$PWD; COPIE=$(mktemp -d)/main
git worktree add -q --detach "$COPIE" "$MERGE"
cd "$COPIE"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
[ -s "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" ] || stop "clé absente"
controle() { LIFEOS_TOOLS="$OUT" ISA_ABS="$PWD/$ISA" bun -e 'const d=process.env.LIFEOS_TOOLS,i=process.env.ISA_ABS;const c=await import(d+"/FullRunCarry.ts"),m=await import(d+"/FullRunBuildGuard.ts");const t=await Bun.file(i).text();const g=m.buildGuard(i,t,m.checkedIscIds(t));const r=c.proveStart(i,6,{featureId:"F0"});const s=Object.keys(r.steps).join(",");const f=c.fingerprintOfIsaFile(i).slice(0,16);console.log("signatures prouvées avec la clé officielle :",s,"| plan",f,"| garde",JSON.stringify(g));process.exit(g.ok&&r.start===6&&s==="1,2,3,4,5"&&f==="1f91e0bfe1a2b725"?0:1)'; }
[ "$(git rev-parse HEAD)" = "$MERGE" ]
[ "$(git rev-parse HEAD^2)" = 67b326e6255b41f4fc6169eea8d5c9f7256d8714 ] || stop "pas un merge commit de la branche"
git diff --quiet HEAD^2 HEAD && echo "main identique à la branche validée"
trap 'echo "ÉCHEC du contrôle"' ERR
git log -1 --format='main %H, parents %p'
$T verify "$ISA"
grep -E '^(phase|progress):' "$ISA"
controle
M=${MECH:-/opt/lifeos-ci-tools/opencode/verify-mech-checks.sh}
bash "$M" --repo . --isa "$PWD/$ISA" --base HEAD^1 --out /tmp/mech.md --json /tmp/mech.json > /tmp/mech.log
grep -E 'Preuves|Secrets' /tmp/mech.log
grep -q 'Preuves : \*\*PASS\*\*' /tmp/mech.log
echo "fichiers restants :"; ls "$DOS"
[ "$(ls "$DOS" | tr '\n' ' ')" = "ISA.md fullrun-carry.json " ]
test -f data/annotation/isc2-rebroadcasts/confirmed-2026-12-23.json
test -f data/annotation/review-750/hf-files.txt
[ -z "$(git status --porcelain)" ]
cd "$ICI"; git worktree remove --force "$COPIE"
[ -z "$(git status --porcelain)" ]
trap - ERR
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#
