# Moteur d'empreintes : quatre références anciennes de l'ISA corrigées (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `22736e99a9dffa1fe2bc962cc56cdbd17108b455`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie pas le script à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "cc619bd7baa7978bbc9ca93ebc31c2b51a361da9e86e7b0107b047a04c603ec5  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : cocher ou décocher une ISC, modifier un autre fichier, éditer l'ISA autrement que par
ce script, lancer un build, un test ou une revue, écrire le carry, réécrire l'historique, pousser, merger, afficher un secret.
Si la commande s'arrête, ne corrige rien et ne contourne rien : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris `{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=22736e99a9dffa1fe2bc962cc56cdbd17108b455
ISA=MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
T="bun ${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
[ -s "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" ] || stop "clé absente"
fps() { LIFEOS_TOOLS="$(dirname "${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}")" ISA_ABS="$PWD/$ISA" bun -e 'const d=process.env.LIFEOS_TOOLS,i=process.env.ISA_ABS;const c=await import(d+"/FullRunCarry.ts");console.log(c.fingerprintOfIsaFile(i),c.progressFingerprintOfIsaFile(i))'; }
trap 'git checkout -q HEAD -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
$T verify "$ISA"
[ "$(grep -oE '"scope_fp": *"1f91e0bfe1a2b725' "$(dirname "$ISA")/fullrun-carry.json" | wc -l)" = 5 ]
AVANT=$(fps); [ "${AVANT:0:16}" = 1f91e0bfe1a2b725 ]
COCHES=$(grep -cE '^- \[x\] ' "$ISA")
[ "$(grep -cF -- '`eval/fingerprint.py`' "$ISA")" = 1 ]
$T replace "$ISA" --old '`eval/fingerprint.py`' --new '`api/src/antenly_api/eval/fingerprint.py`'
[ "$(grep -cF -- '- ISC-11: SHA 3607c5f2,' "$ISA")" = 1 ]
$T replace "$ISA" --old '- ISC-11: SHA 3607c5f2,' --new '- ISC-11: relevé 3607c5f2 (introuvable dans le dépôt, remplacé par la dernière preuve),'
[ "$(grep -cF -- '- ISC-16: SHA 3607c5f2,' "$ISA")" = 1 ]
$T replace "$ISA" --old '- ISC-16: SHA 3607c5f2,' --new '- ISC-16: relevé 3607c5f2 (introuvable dans le dépôt, remplacé par la dernière preuve),'
[ "$(grep -cF -- '- ISC-4 (SHA e2a9bac7,' "$ISA")" = 1 ]
$T replace "$ISA" --old '- ISC-4 (SHA e2a9bac7,' --new '- ISC-4 (relevé e2a9bac7 (introuvable dans le dépôt, remplacé par la dernière preuve),'
$T verify "$ISA"
APRES=$(fps); [ "$AVANT" = "$APRES" ]
echo "empreintes du plan et des cases inchangées : les signatures restent valables"
[ "$(grep -cE '^- \[x\] ' "$ISA")" = "$COCHES" ]
grep -qx 'progress: 22/23' "$ISA"
[ "$(git status --porcelain)" = " M $ISA" ]
[ "$(git diff --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "6 6" ]
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fp-engine): 4 références anciennes corrigées, aucun chiffre changé (accord Papa 2026-12-24)"
trap - ERR
git log --oneline --stat "$BASE"..HEAD
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#
