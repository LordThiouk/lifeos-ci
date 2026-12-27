# ISA fr-05 et fr-06, graphe : fr-05 découplé de fr-04, validé par Papa le 2026-12-27

Dépôt antenly, branche `isa/fr-05-fr-06-graphe-2026-12-27`, tête attendue `8680fadbd65d682456a5960b22cdfc12d91715a1`.
Une seule action : exécuter **tel quel** le script ci-dessous, une fois, depuis la racine du dépôt antenly. Rien d'autre.

Interdits : cocher ou décocher une ISC, modifier un autre fichier que les quatre fichiers visés, éditer une ISA autrement que par ces
commandes, lancer un build, un test, une mesure ou une revue, écrire le carry, réécrire l'historique (`reset`, `amend`,
`rebase`), pousser, merger, afficher un secret. Si le script s'arrête, ne le corrige pas : écris `{"status":"fail"}` puis le
message brut dans `/tmp/task_done.md`.

Papa a accepté le 2026-12-27 les textes actuels de fr-05 et fr-06 : le script commence par `adopt`, qui les tamponne sans les modifier.

```bash
bash <<'SCRIPT'
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
[ "$(git rev-parse HEAD)" = 8680fadbd65d682456a5960b22cdfc12d91715a1 ] || { echo "tête inattendue"; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "dépôt non propre"; exit 1; }
trap 'git checkout -- MEMORY/WORK/2026-11-02-fr-05-ucf/ISA.md MEMORY/WORK/2026-11-02-fr-06-classification-emission/ISA.md docs/isa-graph.tsv docs/isa-graph.md; echo "ÉCHEC, fichiers restaurés"' ERR
set -euo pipefail
T="bun $OUTIL"
ISA=MEMORY/WORK/2026-11-02-fr-05-ucf/ISA.md
$T adopt "$ISA"
$T verify "$ISA"
$T replace "$ISA" --old '- requires: 2026-11-02-fr-04-segmentation — frontières de segments pour découper les répétitions' --new '- cross: 2026-11-02-fr-04-segmentation — `fr-04` contient déjà un détecteur de répétitions sur le son brut ; `fr-05` le réutilise au lieu d'"'"'en écrire un second. Aucune des deux ISA n'"'"'attend l'"'"'autre.
- feeds: 2026-11-02-fr-06-classification-emission — contenus répétés nommés par un humain, dont les génériques d'"'"'émission.'
$T append "$ISA" --section Constraints --text '- **Flux continu.** Les répétitions sont cherchées sur le flux audio continu, sans segments en entrée. Les frontières d'"'"'un contenu répété viennent de l'"'"'alignement de ses passages.
- **Une répétition ne donne pas la classe.** Un contenu répété peut être de la parole, de la musique, une pub ou un jingle. Sa nature vient d'"'"'une validation humaine ou d'"'"'un contenu déjà validé, jamais du seul fait qu'"'"'il se répète.
- **Contenus très fréquents.** Le détecteur actuel ignore une empreinte présente plus de 16 fois sur le flux analysé (`MAX_GROUP = 16`). Ce plafond ne doit pas s'"'"'appliquer tel quel à 24 h. Le relever simplement ferait exploser le nombre de comparaisons et les faux rapprochements : la méthode retenue (découverte par tranches puis recherche des contenus déjà trouvés, ou plafond adapté à la durée) est choisie sur mesure, avec sa pureté et son coût publiés.'
$T replace "$ISA" --old '- [ ] **ISC-9** — Deux contenus inconnus distincts ne sont jamais fusionnés. · type: test · check: injection de 100 paires distinctes puis comptage des fusions · threshold: 0 fusion · tool: uv run pytest api/tests/ucf/test_cluster_separation.py · anchors_to: derived: séparation des clusters
' --new '- [ ] **ISC-9** — Deux contenus inconnus distincts ne sont jamais fusionnés. · type: test · check: injection de 100 paires distinctes puis comptage des fusions · threshold: 0 fusion · tool: uv run pytest api/tests/ucf/test_cluster_separation.py · anchors_to: derived: séparation des clusters
- [ ] **ISC-10** — Un contenu très fréquent, comme un jingle diffusé toutes les 5 minutes, est suivi sur 24 h sans être ignoré ni coupé en plusieurs contenus. · type: metric · check: insertion dans un flux réel de 24 h de contenus répétés 10, 17, 50, 100 et 300 fois, d'"'"'une durée de 3 à 20 s, puis comptage des passages rattachés et des clusters ; vérification complémentaire sur des jingles réels validés par écoute · threshold: ≥ 90 % des passages rattachés à chaque niveau de fréquence, 1 seul cluster par contenu, 0 fusion entre contenus distincts, pureté d'"'"'ISC-2 toujours ≥ 95 % avec ce réglage ; temps de calcul et mémoire pour 24 h publiés · tool: uv run python -m antenly_api.eval.ucf --frequent --window=24h (à construire) · anchors_to: derived: décision Papa 2026-12-27
'
$T replace "$ISA" --old '| ISC-9 | test | injection de 100 paires distinctes puis comptage des fusions | 0 fusion | uv run pytest api/tests/ucf/test_cluster_separation.py | derived: séparation des clusters |
' --new '| ISC-9 | test | injection de 100 paires distinctes puis comptage des fusions | 0 fusion | uv run pytest api/tests/ucf/test_cluster_separation.py | derived: séparation des clusters |
| ISC-10 | metric | insertion dans un flux réel de 24 h de contenus répétés 10, 17, 50, 100 et 300 fois, d'"'"'une durée de 3 à 20 s, puis comptage des passages rattachés et des clusters ; vérification complémentaire sur des jingles réels validés par écoute | ≥ 90 % des passages rattachés à chaque niveau de fréquence, 1 seul cluster par contenu, 0 fusion entre contenus distincts, pureté d'"'"'ISC-2 toujours ≥ 95 % avec ce réglage ; temps de calcul et mémoire pour 24 h publiés | uv run python -m antenly_api.eval.ucf --frequent --window=24h (à construire) | derived: décision Papa 2026-12-27 |
'
$T replace "$ISA" --old '- ISC-9 → uv run pytest api/tests/ucf/test_cluster_separation.py — 0 fusion
' --new '- ISC-9 → uv run pytest api/tests/ucf/test_cluster_separation.py — 0 fusion
- ISC-10 → uv run python -m antenly_api.eval.ucf --frequent --window=24h — ≥ 90 % des passages rattachés jusqu'"'"'à 300 passages par 24 h
'
$T replace "$ISA" --old 'Satisfies: ISC-1, ISC-2, ISC-3, ISC-4, ISC-5, ISC-6, ISC-7, ISC-8, ISC-9' --new 'Satisfies: ISC-1, ISC-2, ISC-3, ISC-4, ISC-5, ISC-6, ISC-7, ISC-8, ISC-9, ISC-10'
$T append "$ISA" --section Decisions --text '- 2026-12-27 (décision Papa) : `fr-05` ne dépend plus de `fr-04`, car la détection de répétitions se fait sur le son brut. Le plafond de 16 occurrences est à lever ou à adapter pour 24 h (ISC-10). Limite connue et publiée : le détecteur ignore les répétitions de moins de 3 s.'
$T verify "$ISA"
grep -q '^progress: 0/10$' "$ISA"
grep -q '^phase: marking$' "$ISA"
! grep -q '^- requires: 2026-11-02-fr-04' "$ISA"

ISA=MEMORY/WORK/2026-11-02-fr-06-classification-emission/ISA.md
$T adopt "$ISA"
$T verify "$ISA"
$T append "$ISA" --section Dependencies --text '- cross: 2026-11-02-fr-05-ucf — les génériques répétés et nommés par un humain servent d'"'"'indice du type d'"'"'émission qui commence. Aide facultative : `fr-06` se construit et se mesure sans elle, et un générique n'"'"'est jamais une preuve à lui seul.'
$T append "$ISA" --section Decisions --text '- 2026-12-27 (décision Papa) : les contenus répétés nommés dans `fr-05` seront essayés comme indice de type d'"'"'émission. Le gain sera mesuré avec et sans cet indice avant toute adoption. Aucun critère n'"'"'est changé.'
$T verify "$ISA"
grep -q '^progress: 0/7$' "$ISA"

python3 - <<'PY'
import csv
def change(p, paires):
    t = open(p, encoding="utf-8").read()
    for a, b in paires:
        assert t.count(a) == 1, (p, a, t.count(a))
        t = t.replace(a, b)
    open(p, "w", encoding="utf-8").write(t)
change("docs/isa-graph.tsv", [
    ("fr-05-ucf\t2026-11-02-fr-05-ucf\tmarking\t0/9\tMVP\tISA/PRD Releases MVP\tfr-02-detection-reference, fr-04-segmentation\t—\t",
     "fr-05-ucf\t2026-11-02-fr-05-ucf\tmarking\t0/10\tMVP\tISA/PRD Releases MVP\tfr-02-detection-reference\tfr-04-segmentation, fr-06-classification-emission\t"),
    ("\tfr-04-segmentation, capture-corpus-24h, annotation-tool\t—\toui\nfr-07-epg\t", "\tfr-04-segmentation, capture-corpus-24h, annotation-tool\tfr-05-ucf\toui\nfr-07-epg\t"),
])
change("docs/isa-graph.md", [
    ("**39 ISA**, 102 flèches", "**39 ISA**, 101 flèches"),
    ("12. fr-05-ucf<br/>0/9 · MVP", "12. fr-05-ucf<br/>0/10 · MVP"),
    ("  fr_04_segmentation --> fr_05_ucf\n", ""),
    ("segments pour fr-05, fr-08, live-channel-detection", "segments pour fr-08, live-channel-detection"),
    ("| 12 | fr-05-ucf | requiert détection et segmentation | 0/9 |", "| 12 | fr-05-ucf | requiert détection ; répétitions sur flux continu | 0/10 |"),
    ("- `annotation-tool` déclare une relation `cross` supplémentaire", "- Décision Papa du 27 déc. 2026 : `fr-05-ucf` ne requiert plus `fr-04-segmentation`. Les liens `fr-05` ↔ `fr-04` et `fr-05` → `fr-06` sont des relations `cross` et `feeds`, sans flèche bloquante.\n- `annotation-tool` déclare une relation `cross` supplémentaire"),
])
G = {r["isa"]: [x for x in r["requires"].split(", ") if x != "—"] for r in csv.DictReader(open("docs/isa-graph.tsv", encoding="utf-8"), delimiter="\t")}
assert len(G) == 39 and sum(map(len, G.values())) == 101
fait = {}
def voir(n):
    assert fait.get(n) != 1, ("cycle", n)
    if n not in fait:
        fait[n] = 1
        [voir(m) for m in G[n]]
        fait[n] = 2
[voir(n) for n in G]
print("graphe : 39 ISA, 101 flèches, sans cycle")
PY
[ "$(git diff --name-only | sort | tr '\n' ' ')" = "$(printf '%s\n' MEMORY/WORK/2026-11-02-fr-05-ucf/ISA.md MEMORY/WORK/2026-11-02-fr-06-classification-emission/ISA.md docs/isa-graph.tsv docs/isa-graph.md | sort | tr '\n' ' ')" ]
trap - ERR
git add -- MEMORY/WORK/2026-11-02-fr-05-ucf/ISA.md MEMORY/WORK/2026-11-02-fr-06-classification-emission/ISA.md docs/isa-graph.tsv docs/isa-graph.md
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m 'isa(fr-05, fr-06): fr-05 découplé de fr-04, contenus très fréquents, graphe à jour (décision Papa du 2026-12-27)'
git show --stat HEAD | tail -6
SCRIPT
```

Écris ensuite `/tmp/task_done.md` : première ligne `{"status":"pass"}`, puis la sortie brute du script. Arrête-toi là.
