# Revue lot P1 — routeur ISA (PR #93)

Dépôt déjà cloné : `LordThiouk/lifeos-ci` sur `cursor/lot-p1-router-dashboard-20c4` (PR #93 brouillon).

## Périmètre STRICT (1–2 fichiers)

- `opencode/isa-pipeline-router.sh`
- `opencode/tests/isa-pipeline-router-test.sh`

Ignore tout le reste (dashboard, workflows, autres lots).

## Mission

Revue **lecture seule**. Vérifie le routeur bash déterministe (0 LLM).

## Interdit

- Aucune modification, commit, push, merge, undraft.
- Ne pas passer / inventer de paramètre `model`.
- N'affiche jamais de secret/token.
- Ne crée **aucun** fichier dans le dépôt (pas de `REVIEW-*.md`).

## Points obligatoires

1. Sortie JSON : `next_step` parmi vera|serena|build-parallel|verify-parallel|max-parallel|max-global|pause-human|close-prep|stop-quota|stop-retry-cap ; `llm:false` ; `max_parallel` défaut 2 réglable.
2. Priorité : stops quota/timeout/oom/limit → `stop-quota` ; retries≥2 + BLOCK → `stop-retry-cap` ; puis vera→serena→build→verify→max→max-global→pause-human / close-prep.
3. Branche `main`/`master` refusée (exit 2). Vera/Serena invalidés si sha ≠ HEAD.
4. `close-prep` seulement si ISA 100 % + Max global PASS + pas de human ouvert ; pas d'appel LLM.
5. Tests couvrent chaque transition listée + plafond 2 essais.
6. 0 réseau / 0 opencode dans le script.

## Rapport final (obligatoire)

Écris **uniquement** `/tmp/task_done.md` :
- 1re ligne JSON : `{"status":"pass"}` ou `{"status":"fail"}`
- Puis markdown :
  - `VERDICT: OK` ou `VERDICT: OK AVEC RÉSIDUS` ou `VERDICT: BLOQUANT`
  - Bloquants (fichier:ligne)
  - Résidus mineurs

Stop. Pas de git.
