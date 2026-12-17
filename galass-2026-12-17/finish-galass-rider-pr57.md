# Terminer PR #57 Galass_Rider — tests anti-régression + nettoyage

Branche de travail : `fix/client-feedback-2026-12-17` (PR #57). Travaille et commite UNIQUEMENT sur cette branche.

## Contexte (état actuel, 3 commits au-dessus de main)
- `67405235` fix(profile) : retire le champ code postal de `lib/presentation/screens/auth/profile_complete/profile_complete_screen.dart` et `lib/presentation/screens/edit_profile/edit_profile_screen.dart`. Ajoute déjà `test/presentation/screens/auth/profile_complete/profile_complete_zip_removed_test.dart` et `test/presentation/screens/edit_profile/edit_profile_zip_removed_test.dart`.
- `f9d90fd9` fix(home) : supprime le scroll vertical imbriqué dans `lib/presentation/screens/home/section/ride_service_section.dart` (retrait du `ConstrainedBox(maxHeight: 500)`, `ListView.builder` avec `shrinkWrap: true` et `physics: const NeverScrollableScrollPhysics()`). Ajoute déjà `test/presentation/screens/home/home_scroll_find_driver_test.dart`.
- `9cc4a7d0` wip(autosave) : modifie `lib/presentation/screens/home/section/ride_create_form.dart` (enveloppe la ligne « moyen de paiement » dans des `Expanded` + ellipsis, probablement contre un débordement horizontal) et retire un import `flutter/material.dart` inutilisé dans les deux tests code postal. Aucun fichier temporaire n'y est visible, mais vérifie.

## Les 2 correctifs produit sont DÉJÀ committés
Ne les refais PAS, sauf si tu trouves un vrai bug (dans ce cas, corrige au minimum et explique dans `task_done.md`).

## À faire
1. Inspecte `9cc4a7d0` :
   - Supprime tout fichier parasite/temporaire éventuellement committé (`task_done.md` d'un run précédent, prompts, artefacts de debug, logs).
   - Évalue la modification de `ride_create_form.dart` : si elle est correcte et sans régression, garde-la et justifie en une phrase ; si elle casse quelque chose ou est hors sujet et inutile, reviens à la version de `f9d90fd9` pour ce fichier. Explique ta décision.
2. Termine / complète des tests widget propres et rapides couvrant LES DEUX correctifs (améliore les tests existants plutôt que d'en dupliquer) :
   1. Le champ code postal est ABSENT sur `profile_complete_screen` et sur `edit_profile_screen` (et les autres champs restent présents).
   2. `RideServiceSection` utilise `shrinkWrap: true` et `NeverScrollableScrollPhysics()` (pas de piège de scroll vertical imbriqué), et le bouton « Trouver un chauffeur » / Find Driver est atteignable sur un viewport mobile.
   Les tests doivent échouer si on réintroduit le code postal ou le scroll imbriqué.
3. Flutter : vérifie si Flutter 3.44.8 est disponible (`which flutter`, ou `/opt/flutter/bin`, ou `$HOME/flutter/bin`). Si disponible, lance `flutter analyze` (objectif 0 issue sur les fichiers touchés ; rapporte le résultat exact) et `flutter test` (rapporte les nombres exacts passés/échoués). Si Flutter est absent, NE LANCE PAS et N'INVENTE AUCUN résultat : écris clairement « Flutter absent, tests non exécutés » dans `task_done.md`.
4. Périmètre strict : NE TOUCHE PAS à `ios/`, `android/`, `pubspec.yaml`, `pubspec.lock`, la logique multi-stops, ni `.github/workflows`.
5. Commite proprement sur `fix/client-feedback-2026-12-17` et pousse. Écris un `task_done.md` clair (à la racine du checkout du job, non committé dans Galass_Rider) : fichiers modifiés, décision sur `ride_create_form.dart`, liste des tests, résultats exacts analyze/test ou « Flutter absent », SHA final.
