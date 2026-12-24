# Moteur d'empreintes : Max sur la feature F0, en lecture seule (accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, PR #101 (brouillon), tête attendue
`4220c5676abcb42a86b4bbe743b6c38bd2887977`. ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`, feature F0 seule.

Tu es **Max**, le dernier regard sur F0. Les trois relecteurs de `verify` ont dit PASS (run 51655138341) : ne recopie pas leur avis,
cherche ce qu'ils ont manqué. Une preuve citée dit où regarder, elle ne vaut pas ton verdict.
Ce n'est ni Max global, ni la clôture.

## Interdits
Lecture seule : aucune modification du code, de l'ISA ou du carry, aucune case cochée, aucun commit, push ou merge, aucun build
relancé dans la chaîne. Aucun secret, IP, e-mail, chemin audio ni titre dans ta sortie : seulement des chiffres agrégés. L'audio
reste sur la machine. N'ouvre pas `tools/annotation-clips`, `tools/engine-bench`, ni `models.txt`.

## 1. Outils
```
command -v cargo rustc rustdoc || { export RUSTUP_HOME=/home/runner/.rustup; export PATH="/home/runner/.cargo/bin:$PATH"; }
cargo --version && rustc --version
```
Si Rust manque encore : `{"status":"fail"}` avec « Rust absent, moteur non vérifié ». Le dépôt a deux projets Python : celui du moteur est
`api` (`uv run --project api …` depuis la racine, ou `uv run …` depuis `api/`).

## 2. À rejouer, une fois
Une commande muette 360 s est coupée : lance les longues en arrière-plan vers un fichier et affiche l'avancement toutes les 60 s.
- Depuis `engine/` : `cargo fmt --all -- --check` ; `cargo clippy --all-targets -- -D warnings` ; `cargo test --all`
  (attendu 42 et 1 passés, 1 ignoré).
- Depuis `api/` : `uv sync`, puis `uv run pytest ../engine/tests -q -rs`. Attendu **43 passés, 1 sauté** ; seul saut admis :
  `test_index_perf.py` (ISC-4, 8 cœurs requis). Un saut « cargo/rustc absent » = fail.
- `git diff 9f78f19 HEAD -- engine` : seulement deux commentaires de `config.rs`, `score_threshold: 0.107969` inchangé.
- Ne relance pas les bancs complets de 10 000 et 100 000 extraits. Un petit sondage sur `$CORPUS_DIR` est permis, nommé comme tel.

## 3. Preuves officielles (runs de LordThiouk/lifeos-ci)
| Run | Ce qu'il prouve |
|---|---|
| 51525175240 | 13 mesures vertes sur `9f78f19` (run marqué annulé : seul le job ISC-10 était bloqué sur l'installation de ffmpeg) |
| 51528413973 | ISC-10 rejoué : 98,92 % |
| 51650288835 | Sur `97e955c` : fmt, clippy, ruff, 42 et 1 tests Rust, 43 tests moteur, 1665 tests API ; binaire identique octet pour octet à `9f78f19` (rustc 1.100.1) |
| 51651947920 | 26 preuves ré-ancrées dans l'ISA par l'outil officiel |
| 51652360064 | Signature du build |
| 51654652005 | Décision ISC-16 notée dans l'ISA |
| 51655138341 | `verify` : 3 rôles PASS, porte automatique verte pour chacun (8 passés, 1 sauté), signé dans `4220c56` |

Depuis `97e955c`, seuls l'ISA et `fullrun-carry.json` ont changé.

## 4. Décisions de Papa, à ne pas rejuger
- **ISC-12** : reportée en phase 2, non cochée. Son absence n'est pas un motif de blocage.
- **ISC-13** : la sonde choisit 0,036383, le moteur garde 0,107969, plus strict. Écart documenté.
- **ISC-16** : option A, écart accepté. Sur 10 000 extraits par condition : décalage de 1 s, 11 faux ; vitesse -1 %, 0 ; vitesse +1 %, 1.
  Le signal propre en a 12 (ISC-1).
- **ISC-2** : 0 faux positif sur 100 000 hors les 85 rediffusions confirmées ; 0,085 % avec elles. Les deux chiffres sont publiés.
- **ISC-4** : mesurée par Nix sur 8 cœurs (42,1 / 42,8 / 43,5 s, p95 au plus 11,8 ms) ; au-dessus de 60 s sous forte charge extérieure, noté.
- **A1 et ISC-23** : comparaisons isolées faites par Nix. Tu n'as pas acr-senegal : contrôle seulement qu'`engine/` n'en porte aucune trace.
- **Gardés pour un lot de durcissement après la clôture** : pas de plafond de taille audio avant chargement en mémoire ; ordre des données
  non contrôlé dans un index falsifié ; commentaire de `config.rs` (saturation à 8 pics, 10 dans la doc). Ne bloque pas dessus, sauf si
  tu prouves une conséquence plus grave que celle décrite.

## 5. Ce que tu dois juger
1. Chaque ISC cochée est-elle vraiment soutenue par sa preuve, son test et son seuil ? Un test peut-il passer alors que le critère est faux ?
2. Les chiffres de l'ISA se contredisent-ils entre eux, ou avec le code et la doc ?
3. Reste-t-il un défaut réel qui rendrait F0 dangereuse à fusionner : mauvais résultat silencieux, plantage, réseau, licence, secret ?

Bloque seulement pour un défaut réel et démontré (fichier, ligne, preuve). Le reste va en « remarques ».

## 6. Verdict
Écris `/tmp/task_done.md`. Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis : versions ; sorties finales des tests ;
points bloquants ; remarques nouvelles ; **PROUVÉ par moi** séparé de **PAS VÉRIFIÉ par moi**. Puis arrête-toi.
