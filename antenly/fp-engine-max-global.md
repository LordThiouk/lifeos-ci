# Moteur d'empreintes : Max global, en lecture seule (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, PR #101 (brouillon). Tête attendue : le commit
`isa(fp-engine): 4 références anciennes corrigées, aucun chiffre changé (accord Papa 2026-12-24)`, dont le parent est `22736e9`. ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`.

Tu es **Max global** : tu juges la **cohérence d'ensemble** avant la clôture. L'ISA n'a qu'une feature, F0, déjà PASS chez Max
(run 51663826775). Ne refais pas sa revue ligne par ligne : cherche ce qui ne tient pas quand on regarde le tout.
Ce n'est pas la clôture : ne change pas `phase:`.

## Interdits
Lecture seule : aucune modification du code, de l'ISA ou du carry, aucune case cochée, aucun commit, push ou merge, aucun autre workflow
lancé. Aucun secret, IP, e-mail, chemin audio ni titre dans ta sortie : seulement des chiffres agrégés. N'ouvre pas
`tools/annotation-clips`, `tools/engine-bench`, ni `models.txt`.

## 1. Outils
```
command -v cargo rustc rustdoc || { export RUSTUP_HOME=/home/runner/.rustup; export PATH="/home/runner/.cargo/bin:$PATH"; }
cargo --version && rustc --version
```
Si Rust manque encore : `{"status":"fail"}` avec « Rust absent, moteur non vérifié ». Le projet Python du moteur est `api`.

## 2. À rejouer, une fois
Une commande muette 360 s est coupée : lance les longues en arrière-plan vers un fichier et affiche l'avancement toutes les 60 s.
- Depuis `api/` : `uv sync`, puis `uv run pytest ../engine/tests -q -rs`. Attendu **43 passés, 1 sauté** ; seul saut admis :
  `test_index_perf.py` (ISC-4, 8 cœurs requis). Un saut « cargo/rustc absent » = fail.
- Depuis `engine/` : `cargo test --all` (attendu 42 et 1 passés, 1 ignoré).
- `git diff 9f78f19 HEAD --stat` : dans `engine/`, seulement deux commentaires de `config.rs` ; le reste est l'ISA et le carry.
- Ne relance pas les bancs complets de 10 000 et 100 000 extraits.

## 3. Preuves officielles (runs de LordThiouk/lifeos-ci)
| Run | Ce qu'il prouve |
|---|---|
| 51525175240, 51528413973 | Mesures sur `9f78f19` (le premier est marqué annulé : seul le job ISC-10 était bloqué, rejoué dans le second) |
| 51650288835 | Sur `97e955c` : fmt, clippy, ruff, tests Rust, moteur et API verts ; binaire identique octet pour octet à `9f78f19` |
| 51651947920, 51654652005 | Preuves ré-ancrées, décision ISC-16 notée |
| 51652360064 | Signature du build |
| 51655138341 | `verify` : 3 rôles PASS, portes automatiques vertes, signé |
| 51663826775 | Max sur F0 : PASS |
| 51667167822, 51667587665 | ISC-3 dans deux conteneurs (Debian 12, glibc 2.36, et Fedora 43, glibc 2.42) : 0 fenêtre différente sur 1 000 ; preuve écrite dans `22736e9` |

## 4. Décisions de Papa, à ne pas rejuger
- **ISC-12** : second moteur CQT reporté en phase 2, non coché. Progression attendue : 22/23.
- **ISC-13** : la sonde choisit 0,036383, le moteur garde 0,107969, plus strict. Écart documenté.
- **ISC-16** : option A, écart accepté (11 faux, 0 et 1 sur 10 000 par condition ; signal propre : 12).
- **ISC-2** : 0 faux positif sur 100 000 hors les 85 rediffusions confirmées ; 0,085 % avec elles. Les deux chiffres sont publiés.
- **ISC-4, A1, ISC-23** : mesures et comparaisons faites par Nix, non rejouables ici.
- **Gardés pour un lot de durcissement après la clôture** : plafond de taille audio avant chargement ; ordre des données d'un index falsifié ;
  commentaire « 8 pics » contre 10 dans la doc ; repli des sondes ISC-18 et ISC-19 quand tous les points ont des faux positifs ; test sans
  appel externe qui passe sans `strace` ; lot interrompu par un fichier audio illisible. Ne bloque pas dessus, sauf conséquence plus
  grave prouvée.

## 5. Ce que tu dois juger
1. **ISA** : but, périmètre, critères, anti-critères A1 à A4, décisions et dernières preuves disent-ils la même chose ? Les anciennes
   preuves, datées par commit, sont un historique : seule la dernière par critère compte.
   Les commits `3607c5f2` et `e2a9bac7`, cités par trois anciens relevés, sont introuvables et signalés comme tels : c'est connu.
2. **ISA, code et doc** : version `ant-fp-1`, seuil, 6 paires par pic, 4 pics par trame, portée de 12 s : mêmes valeurs partout ?
3. **Carry** : étapes 1 à 5 `pass`, `scope_fp` commençant par `1f91e0bfe1a2b725`. L'étape 6 n'est pas signée, c'est normal ici.
4. **PR entière** (`git diff --stat origin/main...HEAD`) : un fichier hors sujet, un secret, un gros binaire ou une dépendance sous GPL ?
   Des fichiers de travail peuvent être listés en remarque : leur nettoyage attend l'accord de Papa.
5. Un défaut réel interdit-il la clôture ?

Bloque seulement pour un défaut réel et démontré (fichier, ligne, preuve). Le reste va en « remarques ».

## 6. Verdict
Écris `/tmp/task_done.md`. Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis : versions ; sorties finales des tests ;
points bloquants ; remarques ; fichiers de travail repérés ; **PROUVÉ par moi** séparé de **PAS VÉRIFIÉ par moi**. Puis arrête-toi.
