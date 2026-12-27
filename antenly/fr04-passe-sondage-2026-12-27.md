# ISA fr-04 : protocole de sondage de 30 min, décisions de Papa du 2026-12-27 (11:40 à 11:50)

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `78682b94552c16907b046ab8b2ee499ccd729f32`.
Une seule action : exécuter **tel quel** le script ci-dessous, une fois, depuis la racine du dépôt antenly. Rien d'autre.

Interdits : cocher ou décocher une ISC, modifier un fichier hors des ISA du script, éditer une ISA autrement que par ce
script, lancer un build, un test, une mesure ou une revue, écrire le carry, réécrire l'historique, pousser, merger,
afficher un secret. Si le script s'arrête, ne le corrige pas : écris `{"status":"fail"}` puis le message brut dans
`/tmp/task_done.md`.

```bash
bash <<'SCRIPT'
export OUTIL="${OUTIL:-$(realpath ../lifeos/LIFEOS/TOOLS/ISATool.ts)}"
trap 'git checkout -- MEMORY/WORK; echo "ÉCHEC, fichiers restaurés"' ERR
set -euo pipefail
[ "$(git rev-parse HEAD)" = 78682b94552c16907b046ab8b2ee499ccd729f32 ]
[ -z "$(git status --porcelain)" ]
D=$(mktemp -d)
for f in apply.py ops.json expected.json; do
  curl -fsSL -o "$D/$f" "https://raw.githubusercontent.com/LordThiouk/lifeos-ci/afd125c167491bc1352c2182fc238451db338d48/antenly/fr04-passe-sondage-2026-12-27/$f"
done
printf '%s  %s\n' e0a057e83666d3a1aa9c44dbfd0fbb6d1e85504bdafd078f44b01f422bda2750 "$D/apply.py" 85e302d79ef09d0e50435d41640b362ffd4f018abc890f64afeb3c69e6387a0d "$D/ops.json" 3c633f06cd0ec3344d3cbd499b7b4d4d68e8b466360684d606f82f0b72a66e38 "$D/expected.json" | sha256sum -c -
python3 -I "$D/apply.py" "$OUTIL" --check-before
F=MEMORY/WORK/2026-11-02-fr-04-segmentation/ISA.md
git diff --name-only | grep -q fr-04-segmentation
git diff --name-only
grep -q '^progress: 3/12$' "$F"
grep -q '^phase: build$' "$F"
[ "$(grep -cE '^- \[x\] \*\*ISC' "$F")" = 3 ]
python3 scripts/check/fr04_threshold_state.py >/dev/null
trap - ERR
git add -- MEMORY/WORK
git -c user.name="Papa Diop" -c user.email="76528706+LordThiouk@users.noreply.github.com" commit -q -m "isa(fr-04): protocole de sondage 30 min, ISC-4 et ISC-6 transférés, ISC-12 non bloquant (décisions Papa) [skip ci]"
git show --stat HEAD | tail -5
SCRIPT
```

Écris ensuite `/tmp/task_done.md` : première ligne `{"status":"pass"}`, puis la sortie brute du script. Arrête-toi là.
