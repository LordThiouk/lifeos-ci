# R3 (Backend) — Lot client F0 : cocher ISC-5 avec la preuve confirmée

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`, feature **F0 · Transversal**.

## Contexte (Papa a vérifié lui-même la preuve — à citer telle quelle, ne refais pas la recherche)

ISC-5 exige qu'un ISC enfant `ISC-N.1` existe dans l'ISA phone-auth du Rider, avant tout code sur login/OTP/inscription, sans renuméroter les ISC d'origine. C'est confirmé, en lecture seule, dans un clone complet (non superficiel) de `Galass_Rider` :

```
commit 93cf83d935c39e94309633cdb11202a4093bf4d4
Author: Papa Diop
Date:   Fri Nov 27 13:49:58 2026 +0000
    docs(isa): ISC-5 — ISC-4.1 enfant OTP Rider dans l'ISA phone-auth

 .claude/PAI/MEMORY/WORK/galass-phone-auth-876543/ISA.md | 4 ++++
 1 file changed, 4 insertions(+)
```

Diff (`git show 93cf83d935c39e94309633cdb11202a4093bf4d4 -U0`) : 4 lignes ajoutées, **0 supprimée** — ajout pur de l'ISC-4.1 (« L'écran OTP du Rider conserve le numéro masqué... »), pas de renumérotation.

La tentative précédente (run `backend-lot-f0-fix-isc3-isc5-r2`) avait conclu à tort que ce SHA était introuvable — c'était un clone superficiel (`--depth`) qui ne remontait pas jusqu'au 27 novembre. Un clone complet le résout sans ambiguïté.

## À faire

1. Clone **complet** (pas de `--depth`) de `Galass_Rider` en lecture seule, ou `git fetch --unshallow` si le clone existant est superficiel, et reproduis toi-même `git cat-file -e 93cf83d935c39e94309633cdb11202a4093bf4d4` (doit réussir) et `git show 93cf83d935c39e94309633cdb11202a4093bf4d4 --stat` (doit montrer 4 insertions, 0 suppression sur `.claude/PAI/MEMORY/WORK/galass-phone-auth-876543/ISA.md`). Si ta vérification diverge de ce que Papa a confirmé, **n'écris rien** sur l'ISA et remonte l'écart exact dans le rapport.
2. Si confirmé : via `ISATool.ts` (jamais d'édition à la main), coche ISC-5 dans l'ISA backend lot, en citant le SHA complet `93cf83d935c39e94309633cdb11202a4093bf4d4` et le fichier `.claude/PAI/MEMORY/WORK/galass-phone-auth-876543/ISA.md` comme preuve (append-only confirmé).
3. `ISATool.ts verify` avant et après l'écriture.
4. `git diff` sur `Galass_backend` : uniquement la claim ISC-5 dans l'ISA. Rien d'autre ne bouge.
5. Commit clair, **push sur la branche**. **Ne touche pas à main/master. Pas de merge.**

## Anti
Pas de secret affiché. Pas de merge, pas de force-push, pas de reset. Ne fabrique aucune preuve : si ta propre vérification du commit ne correspond pas à ce qui est décrit ci-dessus, laisse ISC-5 décochée et explique l'écart. Quota/timeout → écris ce qui est fait dans `/tmp/task_done.md`, `{"status":"fail"}`.

## Après
`/tmp/task_done.md` : SHA HEAD (Galass_backend), confirmation de la vérification du commit Rider (stat + diff reproduits), statut final d'ISC-5 (coché avec preuve, ou décoché avec l'écart constaté).
