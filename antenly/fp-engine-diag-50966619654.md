# Diagnostic en lecture seule — arrêt du run fingerprint-engine 50966619654

Objectif : trouver la cause exacte de l'arrêt du run `isa-pipeline.yml` **50966619654** sur `LordThiouk/antenly` (`isa/fp-engine-2026-12-21`, PR #101), sans modifier aucun fichier produit ni lancer de build.

## Ce que tu dois inspecter (lecture seule uniquement)
1. Vérifier les branches distantes `build/ISA/F0-50966619654` et les branches `fullrun-logs/*` liées au run `50966619654` (via `git fetch origin` sur les refs utiles ou `git ls-remote origin '*50966619654*'`).
2. Lire les logs complets de l'agent qui s'est arrêté sur `50966619654` (fin du journal en direct, code de sortie, timeout, quota modèle, erreur `cargo`/`pytest`/`eval/fingerprint.py`, préflight, gate, etc.).
3. Comparer `isa/fp-engine-2026-12-21` avec `build/ISA/F0-50966619654` (s'il existe) : quels commits ont été poussés, quels fichiers ont bougé, combien d'ISC sont cochées sur chaque branche.
4. Produire un rapport court, clair et structuré en français (**PROUVÉ** vs **PAS VÉRIFIÉ**) :
   - Cause exacte de l'arrêt (avec les lignes brutes d'erreur/timeout) ;
   - Ce qui a réussi / progressé pendant le run (mesures exactes sur `ISC-2`, `8`, `11`, `12`, `16`, `18`, `19`) ;
   - Ce qui reste exactement à faire pour avancer.

## Règles strictes
- Lecture seule : ne modifie aucun fichier du dépôt, ne lance aucun `git commit`, `git push` ou `git merge`.
- N'affiche jamais aucun secret, jeton, IP ou e-mail.