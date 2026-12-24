# Moteur d'empreintes : coche d'ISC-2, ISC-4 et ISC-18 (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `a3c6766c92ef9797e77829560ba15965ae9a1023`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie pas le script à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "66359d04c9ea8adb467a93aafb32700d6d1f2388309c96a3153cf883eaa25c93  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : toucher une autre ISC (ISC-12 et ISC-23 restent ouvertes), modifier un autre fichier, éditer l'ISA autrement que par
ce script, lancer un build, un test ou une revue, écrire le carry, réécrire l'historique, pousser, merger, afficher un secret.
Si la commande s'arrête, ne corrige rien et ne contourne rien : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris `{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=a3c6766c92ef9797e77829560ba15965ae9a1023
ISA=MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md
stop() { echo "ARRÊT : $1"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
T="bun ${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
[ "$(git rev-parse HEAD)" = "$BASE" ] || stop "tête inattendue"
[ -z "$(git status --porcelain)" ] || stop "dépôt non propre"
[ -s "$HOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" ] || stop "clé absente"
trap 'git checkout -q HEAD -- "$ISA"; echo "ÉCHEC, ISA restaurée"' ERR
$T verify "$ISA"
cochees() { grep -oE '^- \[x\] \*\*ISC-[0-9]+' "$ISA" | grep -oE '[0-9]+$' | sort -n | tr '\n' ' '; }
[ "$(cochees)" = "1 3 5 6 7 8 9 10 11 13 14 15 16 17 19 20 21 22 " ]
$T tick "$ISA" --isc ISC-2 --evidence "uv run python -m antenly_api.eval.fingerprint --suite=noncatalog-100k --report-fpr, mesuré sur f4eafe8 (lifeos-ci 51481436233, code 0), engine/ inchangé depuis : 100000 extraits hors catalogue ; sans les 85 rediffusions confirmées, 0 faux positif, borne haute à 95 % 0,002998 % (seuil 0,1 %) ; avec elles, 85 soit 0,085 %, borne haute 0,101792 %. Validé selon la règle Papa du 2026-12-23 sur les rediffusions. Accord Papa 2026-12-24."
$T tick "$ISA" --isc ISC-4 --evidence "uv run pytest engine/tests/test_index_perf.py : test officiel réussi sur 8 cœurs, rapporté par Nix (ingestion 30 jours 41 à 42,6 s, p95 8,6 à 9,5 ms ; commit testé non consigné ici, non rejoué par lifeos-ci). Sur a3c6766 à 4 cœurs (lifeos-ci 51484913919) le test est sauté car il exige 8 cœurs ; estimation publiée 49,3 s et p95 8,5 ms sur 200 requêtes. Seuils 60 s et 200 ms. Accord Papa 2026-12-24."
$T tick "$ISA" --isc ISC-18 --evidence "uv run python -m antenly_api.eval.fingerprint --sweep-pairs-per-peak --report-index-cost, sur a3c6766 (lifeos-ci 51484913919, code 0) : 7 points balayés, 6 paires par pic retenues = actif, rappel 10 dB 73,2 % sur 500 extraits, 0 faux positif sur 200 négatifs, 1208465,81 entrées/h, 29032795,18 octets/h, marge d'une erreur type 1,95 point. Accord Papa 2026-12-24."
$T verify "$ISA"
[ "$(cochees)" = "1 2 3 4 5 6 7 8 9 10 11 13 14 15 16 17 18 19 20 21 22 " ]
grep -qx 'progress: 21/23' "$ISA"
[ "$(git status --porcelain)" = " M $ISA" ]
[ "$(git diff --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "9 6" ]
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fp-engine): coche ISC-2, ISC-4 et ISC-18 (accord Papa 2026-12-24), 21/23"
trap - ERR
git log --oneline --stat "$BASE"..HEAD
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#
