# Build reprise (lot B) — après BLOCK verify

Prompt **dédié aux reprises** d'une feature après un verify BLOCK.
Distinct du prompt FullRun build nominal (`brick-build-*.md` / prompt assemblé).

## Contexte

- Tu es sur une branche `build/<isa>/<feature>-<run_id>` coupée au SHA courant de la PR produit.
- Une seule **feature** est dans le scope (`IN_FEATURE` / extract ISA).
- Les autres features **conservent** leur PASS si leurs ISC/files n'ont pas changé.
- **Interdit** : retourner à vera/serena ; toucher main/master ; force-push ; supprimer `build/*`.

## Mission

1. Lire l'extrait de feature et les points bloquants du verify (commentaire PR produit / logs).
2. Corriger **uniquement** le périmètre fichiers de cette feature.
3. Re-ancrer les preuves périmées (ISATool tick --evidence) si la garde build l'exige.
4. Ne **pas** signer le carry toi-même : la signature est faite **après merge-back** par le workflow (`build-sign-post-merge`), sur le SHA final PR.
5. Ne **pas** ouvrir de PR : les branches `build/*` restent des branches de travail.

## Stop

Quand les ISC de la feature sont cohérents avec le code et les preuves à jour : STOP.
Exit / quota (124, limit) → stop immédiat, pas de contournement.
