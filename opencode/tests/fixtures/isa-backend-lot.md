---
task: "Galass Backend — lot-client (fixture)"
slug: 2026-11-22-galass-lot-client
project: Galass_backend
isa_kind: task
phase: build
progress: 12/24
isa_spec: 2.19.0
---

## Problem

Fixture représentative de l'ISA backend lot (F0–F7 + F2.1) utilisée pour
tester la découpe. Les chemins et ISC sont réalistes mais cette fixture n'est
pas l'ISA de production (elle n'était pas disponible dans l'espace de travail).

## Test Strategy

| isc | type | check | threshold | tool | anchors_to |
|-----|------|-------|-----------|------|------------|
| ISC-1 | phpunit | php artisan test --filter OfferTest | timeout serveur respecté | php artisan test --filter OfferTest | literal |
| ISC-2 | phpunit | php artisan test --filter AuthTest | OTP valide | php artisan test --filter AuthTest | literal |
| ISC-3 | phpunit | php artisan test --filter UploadTest | 200 sous la limite | php artisan test --filter UploadTest | literal |
| ISC-4 | bash | docs/BUGS.md à jour | 0 bug ouvert sans preuve | git grep -n OUVERT docs/BUGS.md | literal |
| ISC-5 | phpunit | php artisan test --filter DispatchTest | une seule offre | php artisan test --filter DispatchTest | literal |
| ISC-6 | phpunit | php artisan test --filter PaymentTest | paiement idempotent | php artisan test --filter PaymentTest | literal |
| ISC-7 | phpunit | php artisan test --filter AdminTest | fiche chauffeur visible | php artisan test --filter AdminTest | literal |
| ISC-8 | bash | php -l app/Services | 0 erreur de syntaxe | php -l app/Services/OfferService.php | literal |
| ISC-9 | phpunit | php artisan test --filter BridgeTest | bridge-2 photo visible | php artisan test --filter BridgeTest | literal |
| ISC-10 | phpunit | php artisan test --filter LocationTest | position live | php artisan test --filter LocationTest | literal |
| ISC-11 | phpunit | php artisan test --filter NotifyTest | push reçu | php artisan test --filter NotifyTest | literal |
| ISC-12 | phpunit | php artisan test --filter WalletTest | solde cohérent | php artisan test --filter WalletTest | literal |
| ISC-13 | bash | php -l app/Http/Controllers | 0 erreur | php -l app/Http/Controllers/OfferController.php | literal |

## Features

### F0 · Auth / OTP / sécurité

Why: l'identité du chauffeur est la porte de tout le reste.

- [x] ISC-1: Le backend refuse un OTP expiré et renvoie un message clair. [preuve: php artisan test --filter AuthTest]
- [x] ISC-2: Le numéro E.164 est normalisé avant stockage. [preuve: php artisan test --filter AuthTest]
- [x] ISC-3: Le rate limit OTP est appliqué par numéro et par IP. [preuve: php artisan test --filter AuthTest]

### F1 · Upload photo / documents

Why: la photo d'inscription doit atteindre l'admin.

- [x] ISC-4: Un fichier sous la limite est accepté (200) et stocké. [preuve: php artisan test --filter UploadTest]
- [x] ISC-5: Un fichier au-dessus de la limite est refusé (422) avec un message clair. [preuve: php artisan test --filter UploadTest]
- [x] ISC-6: La photo est visible dans la fiche chauffeur admin (Bridge-2). [preuve: php artisan test --filter BridgeTest]

### F2 · Offres / dispatch

Why: une seule offre, un seul compte à rebours.

- [x] ISC-7: Un dispatch crée exactement une offre active. [preuve: php artisan test --filter DispatchTest]
- [x] ISC-8: Le compte à rebours suit `offer_timeout` du serveur. [preuve: php artisan test --filter DispatchTest]
- [x] ISC-9: Une offre expirée ne peut plus être acceptée. [preuve: php artisan test --filter DispatchTest]

### F2.1 · Statut en ligne (sous-feature)

Why: le statut en ligne doit survivre au redémarrage.

- [x] ISC-10: Le statut hors ligne est réconcilié au premier chargement après redémarrage. [preuve: php artisan test --filter LocationTest]

### F3 · Paiement / wallet

Why: le solde doit rester cohérent même en cas de retry.

- [x] ISC-11: Un paiement est idempotent sur la clé d'idempotence. [preuve: php artisan test --filter PaymentTest]
- [x] ISC-12: Le wallet refuse un débit supérieur au solde. [preuve: php artisan test --filter WalletTest]
- [x] ISC-13: Le remboursement remet le solde à l'état attendu. [preuve: php artisan test --filter WalletTest]

### F4 · Notifications push

Why: le chauffeur reçoit l'offre même en arrière-plan.

- [x] ISC-14: Un push est envoyé au device actif du chauffeur. [preuve: php artisan test --filter NotifyTest]
- [x] ISC-15: Un token FCM invalide est purgé sans casser le dispatch. [preuve: php artisan test --filter NotifyTest]
- [x] ISC-16: Le payload push contient `offer_timeout`. [preuve: php artisan test --filter NotifyTest]

### F5 · Admin / validation chauffeur

Why: l'admin doit voir et valider la fiche.

- [x] ISC-17: La fiche chauffeur affiche la photo et les documents. [preuve: php artisan test --filter AdminTest]
- [x] ISC-18: La validation admin passe le statut à validé. [preuve: php artisan test --filter AdminTest]
- [x] ISC-19: Un refus admin exige un motif. [preuve: php artisan test --filter AdminTest]

### F6 · Localisation live

Why: le suivi temps réel ne doit pas fuiter entre chauffeurs.

- [x] ISC-20: La position live est isolée par chauffeur. [preuve: php artisan test --filter LocationTest]
- [x] ISC-21: Une position trop ancienne est ignorée. [preuve: php artisan test --filter LocationTest]
- [x] ISC-22: Le statut en ligne est exposé à l'admin. [preuve: php artisan test --filter LocationTest]

### F7 · Qualité / bugs docs

Why: les bugs connus sont fermés avec preuve.

- [x] ISC-23: `docs/BUGS.md` ne contient plus de bug OUVERT sans preuve. [preuve: git grep -n OUVERT docs/BUGS.md]
- [x] ISC-24: `php -l` passe sur `app/Services` et `app/Http/Controllers`. [preuve: php -l app/Services/OfferService.php]
- [x] ISC-25: Le carry build est signé et ancré au SHA courant. [preuve: php artisan test --filter BridgeTest]

## Anti-claims

- Anti: une offre acceptée deux fois pour le même chauffeur.
- Anti: un PASS de feature sans verdict `task_done.md` explicite.
