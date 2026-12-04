# Essai 5 Artemis LOT — GO 07:13 Africa/Dakar

**Verdict :** Artemis **en vol** (dépôt public). Smoke privé **en attente billing**. Pas de relance privée.

## 1) Privé / billing — état

| Run | État |
|---|---|
| Forge F4-30 finish [46231331487](https://github.com/LordThiouk/lifeos-ci/actions/runs/46231331487) | **terminé** `failure` (timeout interne ~06:53) → WIP `3d91187` poussé ; close [46235586617](https://github.com/LordThiouk/lifeos-ci/actions/runs/46235586617) **SUCCESS** tip ISA `303f027` |
| Deploy 06:44 [46234815016](https://github.com/LordThiouk/Galass_backend/actions/runs/46234815016) | `ref` workflow sur branche **`main`** / headSha `7c6ee41` — billing fail 2 s. **Pas moi** : ce run précède mon dispatch 07:06 ; mon seul dispatch = [46236461277](https://github.com/LordThiouk/Galass_backend/actions/runs/46236461277) `ref=9a6f2e78` sur `staging/ms-lot-plus-19-20261129`. Actor API = `LordThiouk` (compte Composio commun). |
| Smoke | **EN ATTENTE** « billing corrigé » + aucun Artemis en cours |

## 2) Checkout Rider/Driver dans Artemis

`actions/checkout` + `token: secrets.GALASS_REPO_TOKEN` — **clone via jeton**, pas de minutes Actions des dépôts privés. Minutes = runner **public** `galass-emu-actions-pub` uniquement.

## 3) Essai 5 — run

| Champ | Valeur |
|---|---|
| Run | [46236969860](https://github.com/LordThiouk/galass-emu-actions-pub/actions/runs/46236969860) |
| Tip emu | `0d3c0cb` @ `cursor/e2e-lot-l5-admin-wire-e410` |
| Inputs | `lane=b` `scenario=lot` `rider_ref=feat/lot-w2-rider` (`cc65dbc`) `driver_ref=feat/lot-w2-driver` (`42a298f`) |
| Job `e2e` | **in_progress** depuis 07:13:09Z (démarré OK — pas de billing) |
| PR emu #19 | non mergée |

## 4) APK téléchargeables ?

**Non.** Step nommé « Build APK … **pas d'upload** ». Artifacts publiés uniquement :
- `staging-e2e-diag-text`
- `staging-e2e-evidence-encrypted` (gpg, `e2e-out` seulement — **pas** `apk/`)
- `staging-e2e-smoke-log`

→ Papa **ne pourra pas** télécharger les APK tip depuis ce run pour le téléphone. Il faudra un builder dédié (autre workflow) ou ajout d’upload (hors scope maintenant).

## Règles
Pas de cancel · pas de smoke/deploy pendant l’essai · privé gelé jusqu’à « billing corrigé ».
