# Antenly fingerprint maison — Build 0.2 (Nix 2026-12-09 11:45 Dakar)

Dépôt antenly, branche `fix/isc15-replay-speech-rule-2026-11-16` @ `04856028`.
ISA : `MEMORY/WORK/2026-11-15-fingerprint-engine-maison/ISA.md`.

Ton rôle : **Forge seule**, phase build.

## Tranche de ce job (une seule)
**0.2 — Vague 0 Gel commun** (Forge) : confirmer le catalogue : `(a)` si les 610 Deezer sont déjà le catalogue du banc, sinon `(c)` catalogue gelé dédié ; jamais `(b)`.
Ancres : ISA `:217`–`:227` (décisions Papa) ; `docs/research/acr-senegal-reuse.md:1` (concept seulement).
Preuve : script d'inventaire : compte 610 et fige son sha256 ; refuse `(b)`. Dépend de : 0.1 (déjà signée).

## Preuves périmées
Si la garde signale des preuves périmées : **rejoue** leurs contrôles, puis recocher seulement via `ISATool tick --evidence` avec preuve fraîche. Ne recolle pas une date. Ne signe pas le carry à la main.

## Interdits
- Pas de merge, pas de push main, pas de force-push, pas de model=, pas de task.yml ISA.
- Pas de close, verify, max. Pas d'autre tranche.
- **Ne coche pas ISC-20. Ne rouvre pas les choix ISC-20.**
- Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## /tmp/task_done.md (une seule écriture)
Première ligne : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis résumé (SHA, catalogue 0.2 option a/c, sha256, ticks le cas échéant).
