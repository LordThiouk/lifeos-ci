# Clôture ISA fr-01 — ratification des 4 ISC MVP restantes après le soak live 24 h v3 (Papa 2026-12-20)

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` (PR #53), tête attendue `acb3af70`. ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Ton rôle : mise à jour de l'ISA uniquement. Aucun code produit. Un seul objectif : ratifier les 4 ISC MVP prouvées par le soak 24 h v3 et clôturer l'ISA fr-01 proprement, puis laisser verify s'enchaîner et s'arrêter sur pause-human. Ne merge jamais.

## Méthode obligatoire
- Toute modification de l'ISA passe UNIQUEMENT par les outils ISA LifeOS (`bun LIFEOS/TOOLS/ISATool.ts` : `human-tick`, `append`, `replace`, `verify` ; `ISAGate.ts` ; CheckCompleteness). Jamais d'édition à la main du fichier ISA, jamais de recolle de SHA ou de `isa_stamp`.
- Respecter strictement l'ordre verrouillé des 17 sections ISA LifeOS. Ne pas créer de section hors schéma ; si une section demandée (par ex. Changelog) n'existe pas dans ce fichier, consigner l'entrée dans la section prévue par le schéma (Decisions) sans casser l'ordre.
- Aucune régression : les ISC déjà cochées `[x]` restent cochées, aucune ISC n'est décochée ni supprimée, le texte des claims n'est pas réécrit.
- `ISATool verify` doit sortir OK à la fin ; joindre la sortie brute de `verify` et de `ISAGate.ts` dans le rapport.
- Auteur des commits : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## Ratification Papa Diop — 2026-12-20T01:50:00Z (heure de Dakar)
Papa a ratifié explicitement les 4 ISC MVP ci-dessous sur les preuves brutes du soak live 24 h v3 (décision « Go » après lecture du rapport de fin de soak et de `cost_report`).
ISC-1, ISC-2, ISC-3 et ISC-20 portent `[scope:human — …]` : elles se cochent avec `ISATool.ts human-tick` (signée), jamais avec `tick`. Si la signature humaine n'est pas possible dans ce job (clé absente ou refus), NE PAS contourner la garde : laisser la claim ouverte, écrire la preuve dans Verification et signaler dans le rapport que la ratification doit passer par `/human-tick` sur la PR #53.

### Preuves communes du soak 24 h v3 (Hermes, lecture seule)
- Commit `acb3af70`, image `antenly-ingest-v2:soak-v3-hls`.
- Début `2026-12-19T00:49:57Z`, fin `2026-12-20T00:55:03Z`, `exit_code=0`, conteneurs arrêtés proprement.
- Audit calé à `as-of=2026-12-20T00:54:03Z` (= fin − 60 s), comme prévu avant le lancement.
- 103 974 segments, dont 103 719 `alive` et 255 `silent`, 0 simulé.
- Disponibilité `99,925 %` = `34460/34486` ≥ `99,5 %`.
- Réserve connue (à consigner, sans bloquer) : recalculés à l'heure exacte de fin (00:55:03Z), les 3 audits de trous échouent parce que la fenêtre observée fait 86 391 à 86 399 s, soit 1 à 9 s de moins que 24 h (dernier segment terminé un peu avant l'arrêt) ; le message dit seulement que la fenêtre est trop courte, pas qu'il existe un trou de plus de 300 s.

### ISC à ratifier et cocher `[x]` — uniquement ces 4
1. **ISC-1** (F1 · Soak HTTP 24 h) : `audit_gaps_http` `rc=0` — `OK source=http chaines=10 max_gap<=300s fenetre=24h au=2026-12-20T00:54:03Z mode=probes` (86 691 segments, 1 coupure/reconnexion `allodakar-radio-tamtam` à 20,3 s).
2. **ISC-2** (F2 · Soak HLS 24 h) : `audit_gaps_hls` `rc=0` — `OK source=hls chaines=1 max_gap<=300s fenetre=24h au=2026-12-20T00:54:03Z mode=probes` (`a2i-tv-1080p`, 8 664 segments, 1 coupure/reconnexion à 30,1 s).
3. **ISC-3** (F6 · Soak Icecast 24 h) : `audit_gaps_icecast` `rc=0` — `OK source=icecast chaines=1 max_gap<=300s fenetre=24h au=2026-12-20T00:54:03Z mode=probes` (`africa-no-1`, 8 619 segments, 1 coupure/reconnexion à 30,1 s).
4. **ISC-20** (F5 · Coût cadences 24 h) : `cost_report` `rc=0` — `OK cout mesure fenetre=2026-12-19T00:00:00Z..2026-12-20T00:00:00Z cadences=[10, 30]` (576 lignes = 12 chaînes × 24 h × 2 cadences, 0 ligne à 0 octet ; 57,63 Mo/h pleine sur radios HTTP, 57,55 Mo/h HLS, 57,27 Mo/h Icecast ; 1,33 Go/chaîne soit 16,01 Go total sur 24 h calendaires ; `10s == 30s` en octets WAV ; RAM constante 26,9 Mo/chaîne ; ~2,1 % vCPU/chaîne).

### Ne PAS cocher
- **ISC-5**, **ISC-6**, **ISC-8** restent `[ ]` : `DROPPED` / `phase-2`, hors MVP selon les décisions de Papa déjà inscrites. Ne pas modifier leurs marqueurs.

## Décision produit de Papa (2026-12-20) — cadence
À documenter dans `Decisions` et dans la preuve d'`ISC-20` : **cadence par défaut retenue = `10 s`** (indispensable pour tenir la latence de détection < 30 s au p95 et capturer les spots/jingles courts, à coût d'ingestion identique puisque 10 s et 30 s produisent le même volume WAV), avec **`30 s` conservée comme levier produit configurable par chaîne** (mode éco pour les chaînes secondaires).

## Sections à mettre à jour
- `Verification` : une ligne de preuve par ISC ratifiée (ISC-1, ISC-2, ISC-3, ISC-20) avec la sortie brute ci-dessus, la ratification Papa `2026-12-20T01:50:00Z`, et `[@acb3af70]`.
- `Decisions` : ratification Papa des 4 ISC MVP (2026-12-20) ; décision cadence 10 s par défaut / 30 s levier ; réserve « audit à la fin exacte » ci-dessus.
- `Remaining Work` : indiquer 0 ISC MVP ouverte (seules ISC-5, ISC-6, ISC-8 restent `[ ]`, hors MVP / reportées).
- `Changelog` (ou section prévue par le schéma si absente) : entrée 2026-12-20 clôture fr-01 MVP.
- Frontmatter : `progress` recalculé par l'outil, `updated` à jour, et statut/phase de l'ISA mis à l'état de clôture prévu par le schéma ISA LifeOS (sans inventer d'état hors schéma).

## Règles
- Ne rien casser dans le code ni dans les tests : ne modifier aucun fichier hors du dossier de l'ISA ; `pytest api/tests/ingest` doit rester vert (rejouer et joindre la sortie brute).
- Ne pas modifier `buildGuard` ni `verify-mech-checks`, ni les seuils 300 s / 24 h / 99,5 %, ni `audit_gaps` / `cost_report`.
- Aucun secret, jeton, adresse IP ou e-mail dans le code, les logs, l'ISA ou le rapport.
- Pousser le commit sur `isa/fr-01-vera-2026-11-26` (PR #53), laisser `verify` s'enchaîner, et s'arrêter sur `pause-human`. Pas de merge, pas de push sur main, pas de force-push.

## /tmp/task_done.md
{"status":"pass"} ou {"status":"fail"}, puis résumé : SHA du commit, état de ISC-1/2/3/20 (cochées ou non, et pourquoi), sorties `ISATool verify` / `ISAGate`, pytest.
