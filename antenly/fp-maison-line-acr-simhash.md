# Antenly maison — ligne acr-simhash (4 mesures courtes) (Nix 2026-12-10 18:40 Dakar)

Branche `cursor/maison-simhash-1840-618d` @ `7f796ec73d31` (ne pousse PAS sur form/isc15… ni sur la branche ffprobe).
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.
extra : `acr-senegal` sous `extra/acr-senegal` (hors dépôt antenly).

Ton rôle : **Forge**. **Ne relance pas** maison-pics-probe-1745. **Ne coche pas ISC-20.** Pas de rappel/FP lot.

## Objectif
Publier **seulement** les mesures qui tiennent sous 28 min pour la ligne **acr-simhash** :
`latence`, `taille_empreinte`, `robustesse_bruit`, `robustesse_mp3_64k`.
Laisse `rappel` et `faux_positifs` en `non_mesure` / vides s'ils demandent la passe longue. N'invente aucune valeur.

### Montages RO
1. Corpus gelé 67 fichiers HF → `ANTENLY_FROZEN_CORPUS` → `/cleanroom/frozen/corpus:ro`.
2. `ANTENLY_ACR_REFERENCE=$GITHUB_WORKSPACE/extra/acr-senegal` → `/cleanroom/reference:ro`.
3. `docker compose -f scripts/corpus/cleanroom/compose.yaml run --rm acr-reference --check`.
4. `CLEANROOM_REFERENCE_CMD_SIMHASH` : lanceur relatif à `extra/acr-senegal` (crée-le **uniquement** dans extra/acr-senegal si absent). Puis `--run --line simhash`.
5. Écrit `/cleanroom/out/acr-simhash.json` contrat `{ligne,mesures}` six champs ; rappel/FP peuvent rester `non_mesure`.

## Interdits
Pas de code acr dans antenly. Pas de verify. Pas de pics/maison. Pas de merge, push main, force-push, model=, task.yml ISA. Ne touche pas #41 ni #50.
Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"} puis tableau des 6 valeurs (4 mesurées + 2 non_mesure ok), ISC-20 `[ ]`.
