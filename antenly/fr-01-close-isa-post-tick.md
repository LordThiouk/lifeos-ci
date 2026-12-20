# Clôture ISA fr-01 APRÈS human-tick — décision cadence + résumé soak 24 h v3 + ré-estampille (Papa 2026-12-20)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` (PR #53), tête attendue `f2b1f0bcf18e8b27d4ab371af9be4b54791e68c7`. ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Ton rôle : mise à jour de l'ISA uniquement, en UN seul commit propre poussé sur `isa/fr-01-vera-2026-11-26` (mono-branche : aucune branche `build/*`, aucun merge). Ne merge jamais la PR. Ne lance ni verify ni max.

## État de départ (ne pas défaire)
- Les 4 ISC MVP (`ISC-1`, `ISC-2`, `ISC-3`, `ISC-20`) sont DÉJÀ cochées `[x]` avec leurs 4 signatures `HUMAIN` valides (run human-tick 50580223763, commit `f2b1f0bc`). NE PAS les décocher, NE PAS les recocher, NE PAS réécrire leurs lignes de claim ni leurs lignes de signature `HUMAIN` (section Provenance) : elles doivent rester identiques octet pour octet.
- `ISC-5`, `ISC-6`, `ISC-8` restent `[ ]` : reportées phase-2, hors MVP. Ne pas modifier leurs marqueurs.
- Le commit `f2b1f0bc` porte un `isa_stamp` invalide (`[provenance-mismatch] isa_stamp does not match content`) parce que `isa-human-tick.yml` n'a pas ré-estampillé avec la clé du dépôt. Ce job provisionne `.isa-stamp-key` : toute écriture de l'ISA via `ISATool.ts` ici ré-estampille proprement.

## Méthode obligatoire
- Toute modification de l'ISA passe UNIQUEMENT par les outils ISA LifeOS (`bun LIFEOS/TOOLS/ISATool.ts` : `append`, `replace`, `verify` ; `ISAGate.ts` ; CheckCompleteness). Jamais d'édition à la main du fichier ISA, jamais de recolle de SHA ou de `isa_stamp`, jamais de `human-tick` (déjà fait).
- Si la tête de la branche n'est pas `f2b1f0bc`, ou si une des 4 signatures `HUMAIN` manque : ne rien modifier, écrire `{"status":"fail"}` avec la raison dans /tmp/task_done.md.
- Respecter strictement l'ordre verrouillé des 17 sections ISA LifeOS. Ne pas créer de section hors schéma ; ce fichier n'a pas de section `Changelog` : consigner l'entrée de changelog dans `Decisions`.
- Aucune régression : aucune ISC cochée n'est décochée ni supprimée, le texte des claims n'est pas réécrit, `progress` reste 20/23 (recalculé par l'outil).
- Auteur des commits : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## À écrire
### 1. Decisions — décision produit de Papa du 2026-12-20 (cadence)
Ajouter une entrée datée **2026-12-20** : **cadence `10 s` par défaut** (nécessaire pour tenir le SLA de latence de détection `< 30 s` au p95 et capturer les jingles/spots publicitaires courts ; coût WAV identique à `30 s`, puisque 10 s et 30 s produisent le même volume), **`30 s` conservée comme levier produit éco configurable par chaîne**.

### 2. Verification (+ entrée Decisions tenant lieu de Changelog) — résumé vérifié du soak 24 h v3
Consigner le résumé vérifié du soak live 24 h v3 :
- Début `2026-12-19T00:49:57Z`, fin `2026-12-20T00:55:03Z`, commit `acb3af70`, 12 chaînes, 103 974 segments, 5/5 audits PASS.
- `ISC-1` : HTTP `audit_gaps_http` `rc=0`, 86 691 segments.
- `ISC-2` : HLS `a2i-tv-1080p` `audit_gaps_hls` `rc=0`, 8 664 segments.
- `ISC-3` : Icecast `africa-no-1` `audit_gaps_icecast` `rc=0`, 8 619 segments.
- `ISC-20` : `cost_report` `rc=0`, 576 lignes, 0 ligne `bytes=0`, `57.6 Mo/h`, `10s == 30s` en octets.
- `uptime_24h` `rc=0`, `99.925%` ≥ `99.5%` ; RAM plate `26.9 Mo/chaîne`.
- Ratification Papa des 4 ISC MVP le 2026-12-20 (human-tick run 50580223763).
- Préciser que les données brutes (~16 Go) restent hors dépôt, sur le VPS de soak.
Ne pas inventer d'autres chiffres que ceux-ci.

### 3. Remaining Work et phase
- Mettre à jour `Remaining Work` : 0 ISC MVP ouverte ; seules `ISC-5`, `ISC-6`, `ISC-8` restent `[ ]`, reportées phase-2 hors MVP.
- Frontmatter : `updated` à jour, `progress` recalculé par l'outil ; `phase` laissée ou mise à l'état prévu par le schéma ISA LifeOS (sans inventer d'état hors schéma).

## Vérifications finales obligatoires (sorties brutes dans le rapport)
- `bun LIFEOS/TOOLS/ISATool.ts verify <ISA>` → 0 erreur (plus de `provenance-mismatch`).
- `ISAGate.ts` sur l'ISA → 0 hard.
- CheckCompleteness → 0 erreur.
- Les 4 lignes `HUMAIN` de `ISC-1`, `ISC-2`, `ISC-3`, `ISC-20` sont inchangées (`git diff f2b1f0bc -- <ISA>` ne doit montrer aucune ligne `HUMAIN` modifiée) et les 4 ISC restent `[x]`.
- `git diff --stat f2b1f0bc` ne touche que `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
- `pytest api/tests/ingest` (via `uv run pytest api/tests/ingest`) reste vert.

## Règles
- Ne modifier aucun fichier de code produit ni de test : uniquement `ISA.md`.
- Ne pas modifier `buildGuard`, `verify-mech-checks`, les seuils 300 s / 24 h / 99,5 %, ni `audit_gaps` / `cost_report`.
- Aucun secret, jeton, adresse IP ou e-mail dans le code, les logs, l'ISA ou le rapport.
- Un seul commit, poussé par le workflow sur `isa/fr-01-vera-2026-11-26` (PR #53). Pas de merge, pas de push sur main, pas de force-push, pas de lancement de verify/max.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"}, puis résumé : SHA du commit, état des 4 ISC MVP et de leurs signatures HUMAIN, sorties brutes `ISATool verify` / `ISAGate` / CheckCompleteness / pytest, `git diff --stat`.
