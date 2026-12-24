# Moteur d'empreintes : coche d'ISC-23 et référence exacte d'ISC-4 (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, tête attendue `b35a1bddd694ef38e9f81e357ee1fc8fa5b0a8ab`.
Une seule action : depuis la racine du dépôt antenly, exécuter **exactement** la commande ci-dessous, une fois. Elle extrait le
script de ce prompt, contrôle son empreinte puis le lance. Ne recopie pas le script à la main.

```
export PROMPT=/home/runner/work/_temp/oc/prompt.md; awk '/^#SCRIPT-DEBUT#$/{f=1;next}/^#SCRIPT-FIN#$/{f=0}f' "$PROMPT" > /tmp/maj.sh; echo "3bfa919edc4eefd37a651b87dfdd68573aa0c92cf59a9597281c69c696ebfe71  /tmp/maj.sh" | sha256sum -c && bash /tmp/maj.sh
```

Interdits : toucher une autre ISC (ISC-12 reste ouverte), modifier un autre fichier, éditer l'ISA autrement que par
ce script, lancer un build, un test ou une revue, écrire le carry, réécrire l'historique, pousser, merger, afficher un secret.
Si la commande s'arrête, ne corrige rien et ne contourne rien : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`. Si elle finit par `SCRIPT TERMINÉ` : écris `{"status":"pass"}` puis la sortie brute. Arrête-toi là.

## Script (extrait automatiquement)

#SCRIPT-DEBUT#
set -Eeuo pipefail
BASE=b35a1bddd694ef38e9f81e357ee1fc8fa5b0a8ab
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
[ "$(cochees)" = "1 2 3 4 5 6 7 8 9 10 11 13 14 15 16 17 18 19 20 21 22 " ]
$T tick "$ISA" --isc ISC-4 --evidence "uv run pytest engine/tests/test_index_perf.py, référence exacte livrée par Nix le 2026-12-24 (complète la ligne précédente) : test officiel réussi sur 8 cœurs sur 1f9d895 + isc4-durcissement.patch (sha256 5884059d70ba86fa1cec6c1312dccd6293d7db2a8139c9b45e051629b6ba191c), ingestion 42,6 s (seuil 60 s), p95 8,6 ms (seuil 200 ms). Arbre engine/ identique (git aa27ff7b) à f4eafe8, a3c6766 et b35a1bd, vérifié. Exécution 8 cœurs rapportée par Nix, non rejouée par lifeos-ci."
$T tick "$ISA" --isc ISC-23 --evidence "comparatif isolé livré par Nix le 2026-12-24 (Antenly f4eafe8, acr-senegal exécuté à part, banc review-750, 100 références / 2500 s, 10000 requêtes de 1,8 s par condition ; chiffres rapportés par Nix). ANTENLY : rappel propre 98,92 % (12 faux matchs) ; faux positifs 0/100000 hors rediffusions confirmées, 85/100000 avec ; latence médiane 0,89 ms, p95 3,90 ms (1 processus) ; empreinte 9,67 Mo/h (14,50 avec ancre), index disque 29,03 Mo/h ; bruit 10 dB 73,78 % (10 faux matchs) ; MP3 64 k 98,95 % (15 faux matchs). ACR-PICS (moteur-ucf-2026-11-14) : propre 95,28 % ; faux positifs 0/100000 hors rediffusions, 9/100000 avec ; latence 13,73 / 14,67 ms ; empreinte 1,04 Mo/h, disque 0,55 Mo/h ; bruit 10 dB 29,48 % ; MP3 64 k 93,68 %. ACR-SIMHASH (seuil par défaut 4 votes) : propre 99,74 % ; faux positifs 9554/10000 (95,5 %) ; latence 141,0 / 164,8 ms ; empreinte 2,21 Mo/h, sérialisé 14,02 Mo/h ; bruit 10 dB 88,12 % (1164 faux matchs) ; MP3 64 k 99,66 %. RÉSERVE : les faux positifs de simhash portent sur un échantillon déterministe de 10000 négatifs (1 sur 10), pas sur 100000. 0 octet de code acr-senegal dans antenly. Accord Papa 2026-12-24."
$T verify "$ISA"
[ "$(cochees)" = "1 2 3 4 5 6 7 8 9 10 11 13 14 15 16 17 18 19 20 21 22 23 " ]
grep -qx 'progress: 22/23' "$ISA"
[ "$(git status --porcelain)" = " M $ISA" ]
[ "$(git diff --numstat -- "$ISA" | cut -f1,2 | tr '\t' ' ')" = "6 4" ]
git add -- "$ISA"
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fp-engine): coche ISC-23, référence exacte de la preuve ISC-4 (accord Papa 2026-12-24), 22/23"
trap - ERR
git log --oneline --stat "$BASE"..HEAD
echo "SCRIPT TERMINÉ"
#SCRIPT-FIN#
