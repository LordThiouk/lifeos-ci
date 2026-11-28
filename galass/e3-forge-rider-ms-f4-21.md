# Forge Rider MS — ISC-F4-21 SEUL (séquence Papa F4-33 → carry → F4-21 → F4-28)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`.

Carry tip attendu (Carry16) : **`f75ee2a`**. **Un seul ISC** : **ISC-F4-21**.

## Scope

`getMarkers` en ACTIVE/RUNNING : l'arrêt actif (prochain `completed_at` null) a un style distinct ; les autres arrêts intermédiaires sont **numérotés** et **estompés** (icône/opacity dédiée). S'aligner sur le pattern Driver `ISC-F5-16` (`activeStopIcon` + badges numérotés dimmés) sans copier du code hors map.

## Preuve

- Flutter **3.44.8** · `flutter test test/unit/multistop_map_test.dart` (+ golden map si déjà présent / nouveau golden F4-21 uniquement) · ISATool tick **ISC-F4-21** seul

## Anti-claims

- Pas F4-28 / F4-20 / F4-26 / F4-32 / F4-33. Pas `sosSubTitle`. Pas `--update-goldens` hors nouveau golden F4-21 strictement nécessaire. Pas main. Pas Artemis. Pas merge.

## STOP

Commit + STOP. Auteur : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.
