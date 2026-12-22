# Merge push perdu + reprise — 08:58 Africa/Dakar

**Verdict :** merge Driver était sur la bonne branche ; **perdu au `rebase` workflow** → seul `161e49e` poussé. Driver **reprise EN VOL**. Rider merge **pas encore** sur remote. Contrôle APK **prompt prêt**, tip **pas encore** (attente fin essai 7).

## 1) Diagnostic (5 lignes)

1. Merge `1a1c74e` fait **sur** `integration/driver-ms-lot-20261129` (livelog : `On branch integration/…`, `show-current` OK) — pas une autre branche.
2. Agent : `git push*` **deny** (normal) ; il compte sur le step **Porte gitleaks… push**.
3. Ce step fait `git rebase origin/<branche>` **sans** `--rebase-merges` : log `Successfully rebased…` puis `Push OK … (161e49e)` alors que `OC_SHA=1a1c74e`.
4. Origin a avancé (ISA `161e49e` @ 08:24:20Z) pendant le job → le rebase a **aplati/vidé** le merge MS ; seul le tip ISA est parti.
5. **Fix prompt (pas workflow)** : repartir du tip distant, `merge --no-ff a8264c9` sur **cette** branche, puis **avant task_done** `fetch` + si besoin `merge --no-ff origin/…` pour que HEAD **contienne** origin → push workflow = FF sans drop.

## 2) Reprise

| Item | État |
|---|---|
| Driver Task reprise | [46245098696](https://github.com/LordThiouk/lifeos-ci/actions/runs/46245098696) prompt `e3-task-driver-ms-lot-repush.md` @ `87535eb` |
| Rider `46240818500` | laisser finir ; tip remote encore `cc65dbc` → reprise même schéma si merge absent |
| Artemis essai7 `46242935419` | **non annulé** |

## 3) Contrôle APK

Prompt `galass/e3-task-emu-apk-unzip-baseurl.md` poussé (`87535eb`).  
**Pas dispatché** tant qu’essai 7 tourne (même branche emu). SHA tip APK = **TBD** après Task post-essai7. Essai 8 = GO Papa seulement.
