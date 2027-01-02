# Runbook — stops & reprises `isa-pipeline`

**Lot P4.** Politique déterministe (0 LLM). Aucun merge, aucun push `main`/`master`, jamais `-f model`.

## Stops durs (pas de relance automatique)

| Signal | Code / statut cellule | `next_step` assembleur | Chaînage |
| --- | --- | --- | --- |
| Timeout dur GHA / opencode | `124` / `TIMEOUT` | `stop-timeout` | **non** |
| OOM / kill -9 | `137` / `OOM` | `stop-oom` | **non** |
| Quota / limit modèles | `quota` / `limit` / `QUOTA` | `stop-quota` | **non** |
| Plafond retries BLOCK (≥2) | `retries≥2` + BLOCK | `stop-retry-cap` | **non** |

Helpers :

- `opencode/isa-pipeline-stop.sh classify --rc 124|137`
- `opencode/isa-pipeline-stop.sh classify --status timeout|oom|quota|limit|retry-cap`
- `opencode/isa-pipeline-stop.sh mark-cell …` (simulation → cellule TIMEOUT/OOM)
- `opencode/isa-pipeline-advance.sh should-advance` refuse déjà `stop-*` / `done`

Soft-timeout P2 (23/28) → `PARTIAL` (CI non rouge) : **ce n’est pas** un stop dur. Reprise PARTIAL ≤2/cellule puis `pause-human` — voir plan § D6.

## `done` (close-prep terminé)

Quand `close_prep=DONE` dans l’état, le routeur émet `next_step=done` (no-op).  
`should-advance` / `successor` / collect → **pas** de re-dispatch.

`close-prep` lui-même : bash pur (`isa-pipeline-close-prep.sh`), refuse si ISC ouvertes / human / `max_global≠PASS`, upsert dash `DONE`, **0** opencode, **0** merge.

## Arrêt voulu après une étape (`stop_after`)

`stop_after=serena` : la chaîne lancée à `vera` passe à `serena`, puis s'arrête (`advance_next=pause-human`, run vert, aucun dispatch).

- Valeurs : `vera`, `serena`, `build-parallel`, `verify-parallel`, `max-parallel`, `max-global`. Vide (défaut) = chaîne complète, comme avant.
- Transmis à chaque lien jusqu'à l'étape visée.
- Inconnu, ou placé avant `next_step` : refus dans `route`, avant toute brique.
- Reprise : relancer avec le `next_step` suivant, sans `stop_after` ou avec une étape plus loin.

## Reprise humaine (après stop)

1. Lire le dash PR (marque `<!-- isa-pipeline-dashboard:v1:… -->`) : cellule + raison + SHA.
2. Corriger la cause (quota → attendre / autre modèle via `models.txt` seul ; OOM → alléger ; timeout → livrable / soft P2).
3. Remettre l’état : effacer `last_stop` **ou** repasser la cellule en `PENDING` / rebuild mono-feature (jamais vera si seule la feature est en cause).
4. Relancer `isa-pipeline.yml` (mêmes `target_repo` / `branch` / `isa_path`, **sans** `model`).
5. Si pause-human : `/human-tick` puis wake **opt-in** `wake_pipeline=true` (défaut false).

## Interdits

- Relance auto aveugle après 124 / 137 / quota / limit / retry-cap.
- Touch des vraies ISA ; E2E seulement sur ISA démo jetable (D5).
- Minutes CI sur le dépôt produit pour le routeur (jobs = lifeos-ci only).
