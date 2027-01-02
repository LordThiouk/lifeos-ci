# Merge-back PR antenly #105 — F2 à F6

Tu travailles dans le dépôt cible déjà cloné, branche `isa/fr-01-social-streams-2026-12-25`.
Tête attendue au départ : `e14609cd6c048adfcf555044851b9ee22e7466c5`.
ISA : `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md`.

Cette tâche termine le merge-back du run build lifeos-ci `53272230738`. Le job `merge_back` a fusionné F2 seulement dans son clone, puis s’est arrêté au conflit F3, sans pousser. La branche PR est donc encore à `e14609cd`. F2 doit être inclus, sinon les preuves ISC-7 à ISC-9 de ce build seraient perdues.

## Interdits

- Ne pousse pas. Le workflow pousse.
- Pas de force-push, pas de rebase, rien sur `main` ou `master`.
- Ne merge pas la PR. Ne sors pas du brouillon. Ne touche pas GitGuardian.
- Ne touche pas aux branches `diag/*`.
- Ne coche aucune ISC. Ne lance pas `ISATool tick`, `untick` ni `human-tick`.
- Ne choisis pas `updated` ni `isa_stamp` à la main. Ne les recopie pas depuis une branche build.
- Ne demande pas la clé de tampon et n’en crée pas.
- Aucun fichier de travail dans le commit : pas de `_prompt*`, `PROMPT*`, `verify*`, `prompts/`, `PLAN-SERENA-*`, ni conflit non résolu.
- Si un fichier autre que cette ISA est en conflit : arrête-toi, n’écris pas de résolution, `task_done` en échec.

## Branches à fusionner

Récupère-les depuis `origin` :

| Feature | Branche | SHA attendu |
| --- | --- | --- |
| F2 | `build/ISA/F2-53272230738` | `bddbb2eecb58fd436f1b40ee9a11d9cb9cef6801` |
| F3 | `build/ISA/F3-53272230738` | `6fd50aa7da5494a8def5dae4f33bd03b8a567ec7` |
| F4 | `build/ISA/F4-53272230738` | `e14609cd6c048adfcf555044851b9ee22e7466c5` |
| F5 | `build/ISA/F5-53272230738` | `47ae9d61a31d48e57fa6a885e58176b3043e2e08` |
| F6 | `build/ISA/F6-53272230738` | `e14609cd6c048adfcf555044851b9ee22e7466c5` |

F0 et F1 sont déjà à cette même tête. F4 et F6 aussi : les fusionner ne doit rien changer. Si un SHA ne correspond pas, arrête-toi.

Ordre : F2, puis F3, puis F4, puis F5, puis F6.

## Résolution de ISA.md

Le seul fichier qui peut différer est l’ISA. Conflit attendu : en-tête `updated` / `isa_stamp`, et lignes de preuve de `## Verification`.

Règle d’union :

- Conserve tout le texte déjà présent sur la tête PR, y compris les preuves anciennes.
- Ajoute chaque ligne de preuve nouvelle écrite par la feature qui l’a produite, sans doublon, sans réécriture, sans suppression.
- ISC-18 et ISC-19 restent identiques, octet pour octet, à la tête `e14609cd`.
- Les lignes nouvelles attendues, à retrouver sur les branches et à conserver telles quelles :

F2, `build/ISA/F2-53272230738` :

```
- ISC-7: timeout 1740 env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_failover_in.py : 2 passed, 252 warnings in 1155.21s (0:19:15) (HEAD e14609cd, fixtures, ffmpeg 7.1.6, bascules <= 10 s vérifiées par assertions, rc=0) [@e14609c]
- ISC-8: timeout 2115 env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_failover_out.py : 2 passed, 24 warnings in 1412.35s (0:23:32) (HEAD e14609cd, fixtures, ffmpeg 7.1.6, bascules <= 10 s vérifiées par assertions, rc=0) [@e14609c]
- ISC-9: timeout 1746 env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_pool_order.py : 3 passed, 2 warnings in 1197.77s (0:19:57) (HEAD e14609cd, fixtures, ffmpeg 7.1.6, une source par fenêtre et ordre vérifiés, rc=0) [@e14609c]
```

F3, `build/ISA/F3-53272230738` :

```
- ISC-10: env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_states.py : 1 passed in 72.10s ; env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_fin_de_direct.py : 2 passed in 73.29s (HEAD e14609cd, fixtures, ffmpeg version 7.1.6 Copyright (c) 2000-2026 the FFmpeg developers, rc=0) [@e14609c]
- ISC-11: env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_coverage.py : 1 passed in 2.29s (HEAD e14609cd, fixtures, ffmpeg version 7.1.6 Copyright (c) 2000-2026 the FFmpeg developers, rc=0) [@e14609c]
- ISC-12: env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_unavailable.py : 6 passed, 10 warnings in 30.79s ; env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_fin_de_direct.py : 2 passed in 73.29s (HEAD e14609cd, fixtures, ffmpeg version 7.1.6 Copyright (c) 2000-2026 the FFmpeg developers, rc=0) [@e14609c]
```

F5, `build/ISA/F5-53272230738` :

```
- ISC-15: env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_licenses.py : 11 passed in 1.20s (HEAD e14609cd, fixtures, ffmpeg 7.1.6, rc=0, 0 GPL/AGPL, 0 mutagen) [@e14609c]
- ISC-16: bash scripts/ingest/check_ffmpeg_lgpl.sh sur le ffmpeg 7.1.6 installé (image Dockerfile.ingest-v2 non construite ici, résultat non identique à celui de l'image) : rc=0, OK ffmpeg LGPL, ffmpeg version 7.1.6 Copyright (c) 2000-2026 the FFmpeg developers, 0 --enable-gpl ni --enable-nonfree (HEAD e14609cd) [@e14609c]
- ISC-17: env UV_PYTHON=3.12 PYTHONUNBUFFERED=1 uv run --frozen --directory api pytest -v tests/ingest/test_social_no_hardcode.py : 27 passed in 2.45s ; gitleaks git --log-opts=HEAD --redact -v : 777 commits scanned, no leaks found, 0 alerte, rc=0 (HEAD e14609cd, fixtures, ffmpeg version 7.1.6 Copyright (c) 2000-2026 the FFmpeg developers) [@e14609c]
```

Place ces neuf lignes à la fin de `## Verification`, dans l’ordre F2, F3, F5, chacune une seule fois.

## Tampon

Une fois le contenu fusionné, et seulement alors :

```
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts set MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md --field phase --value marking
bun ~/.claude/LIFEOS/TOOLS/ISATool.ts verify MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md
```

`set` laisse `phase: marking` et fait recalculer `updated` et `isa_stamp` par ISATool. Si `verify` échoue, arrête-toi. N’affiche pas la valeur de `isa_stamp`.

## Commit

Exactement un commit sur la branche PR, message :

```
merge-back: preuves F2 F3 F5 du build 53272230738 [skip ci]
```

Le commit ne doit modifier que `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md`.
`phase` reste `marking`. `progress` reste `19/19`.

Dans `/tmp/task_done.md`, première ligne `{"status":"pass"}` si tout est fait, sinon `{"status":"fail"}`. Indique le SHA du commit, les neuf preuves présentes, et que ISC-18 et ISC-19 sont inchangées. N’inclus pas la valeur de `isa_stamp`.
