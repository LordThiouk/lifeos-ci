# Moteur d'empreintes : preuve ISC-3 dans deux images de conteneurs (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `4220c5676abcb42a86b4bbe743b6c38bd2887977`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie pas le script à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "f71af2c2e16e4730dd30f9ee3d42aeb6de9adba2a2d9d01cf57ca1ed8c857f9d  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : toucher une autre ISC que ISC-3 (ISC-12 reste ouverte), modifier un autre fichier, éditer l'ISA autrement que par
ce script, lancer un build, un test ou une revue, écrire le carry, réécrire l'historique, pousser, merger, afficher un secret.
Si la commande s'arrête, ne corrige rien et ne contourne rien : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris `{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=4220c5676abcb42a86b4bbe743b6c38bd2887977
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
$T tick "$ISA" --isc ISC-3 --evidence "même binaire (sha256 a294dd7b, commit 4220c56, rustc 1.100.1) exécuté sans réseau dans deux images de conteneurs distinctes, debian:bookworm-slim (Debian 12, glibc 2.36) et fedora:43 (glibc 2.42), bibliothèques mathématiques différentes, lifeos-ci 51667167822, job isc03-conteneurs, https://github.com/LordThiouk/lifeos-ci/actions/runs/51667167822. Signal et découpage du test officiel, 1000 fenêtres de 1,8 s : 0 fenêtre différente. Sorties identiques octet pour octet : condensés des 1000 fenêtres (sha256 d86d6d8e47c3b9cc), empreintes complètes de chaque fenêtre (1650573 octets, sha256 5c8581dfe2d18751), index des 1000 fenêtres (2271640 octets, sha256 5458e759ed970061). Complément du test uv run pytest engine/tests/test_determinism.py, qui compare deux processus sur la même machine : passé (lifeos-ci 51655138341). Écart relevé par Max (lifeos-ci 51663826775), essai demandé par Papa le 2026-12-24. Limite : même processeur x86-64 pour les deux conteneurs."
$T verify "$ISA"
APRES=$(fps); [ "$AVANT" = "$APRES" ]
echo "empreintes du plan et des cases inchangées : les signatures restent valables"
[ "$(grep -cE '^- \[x\] ' "$ISA")" = "$COCHES" ]
grep -qx 'progress: 22/23' "$ISA"
[ "$(git status --porcelain)" = " M $ISA" ]
[ "$(git diff --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "3 2" ]
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fp-engine): ISC-3 prouvée dans deux images de conteneurs (accord Papa 2026-12-24)"
trap - ERR
git log --oneline --stat "$BASE"..HEAD
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#
