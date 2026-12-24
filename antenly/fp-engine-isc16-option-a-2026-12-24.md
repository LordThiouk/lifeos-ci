# Moteur d'empreintes : ISC-16, écart accepté (décision explicite de Papa, 2026-12-24, option A)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `0705c2d5c81e6a9176c3a2297d378ceef13d6508`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie pas le script à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "b612f5dea264b565b8058512c04ef9aba154aabb3ad0fa00b14dcd413776694b  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : toucher une autre ISC (ISC-12 reste ouverte), modifier un autre fichier, éditer l'ISA autrement que par
ce script, lancer un build, un test ou une revue, écrire le carry, réécrire l'historique, pousser, merger, afficher un secret.
Si la commande s'arrête, ne corrige rien et ne contourne rien : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris `{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=0705c2d5c81e6a9176c3a2297d378ceef13d6508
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
AVANT=$(fps); [ "${AVANT:0:16}" = 1f91e0bfe1a2b725 ]
COCHES=$(grep -cE '^- \[x\] ' "$ISA")
$T append "$ISA" --section "Decisions" --text "- 2026-12-24 (décision Papa) : ISC-16, option A, écart accepté. Le 0 match partiel du critère n'est pas tenu à la lettre : sur 10000 extraits par condition (lifeos-ci 51525175240), vitesse -1 % : 0 faux, vitesse +1 % : 1 faux, soit 1 sur 20000 ; décalage de 1 s : 11 faux, du même niveau que les 12 faux du signal propre (ISC-1). Rappel de 98,92 à 99,76 %, au-dessus du seuil de 97 %. Le texte du critère et le plan ne changent pas ; la sonde ne contrôle toujours que le rappel."
$T tick "$ISA" --isc ISC-16 --evidence "uv run python -m antenly_api.eval.fingerprint --suite=known-10k --axis-tolerance, mesuré sur 9f78f19 (lifeos-ci 51525175240, job isc16-axes, code 0), banc radio-review-750-real, 10000 extraits par condition. Décalage temporel de 1 s : 9892 bons (98,92 %), 11 faux (calculé, confirmé par ISC-10, lifeos-ci 51528413973), 97 refus avec raison. Vitesse -1 % : 9976 bons (99,76 %), 0 faux, 24 refus avec raison. Vitesse +1 % : 9973 bons (99,73 %), 1 faux, 26 refus avec raison. Régime fréquentiel absorbé, rappel au-dessus de 97 % partout, pass=true. ÉCART ACCEPTÉ par Papa le 2026-12-24 (option A, voir Decisions) : le 0 match partiel n'est pas tenu à la lettre, 1 faux sur 20000 en vitesse et 11 sur 10000 en décalage, du même niveau que le signal propre (ISC-1, 12 faux) ; la sonde ne contrôle que le rappel. Moteur inchangé depuis la mesure : seuls deux commentaires de config.rs ont changé, binaire identique octet pour octet (rustc 1.100.1, lifeos-ci 51650288835)."
$T verify "$ISA"
APRES=$(fps); [ "$AVANT" = "$APRES" ]
echo "empreintes du plan et des cases inchangées : la signature du build reste valable"
[ "$(grep -cE '^- \[x\] ' "$ISA")" = "$COCHES" ]
grep -qx 'progress: 22/23' "$ISA"
[ "$(grep -c 'ISC-16, option A, écart accepté' "$ISA")" = 1 ]
[ "$(git status --porcelain)" = " M $ISA" ]
[ "$(git diff --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "4 2" ]
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fp-engine): ISC-16, écart accepté (décision Papa 2026-12-24, option A)"
trap - ERR
git log --oneline --stat "$BASE"..HEAD
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#
