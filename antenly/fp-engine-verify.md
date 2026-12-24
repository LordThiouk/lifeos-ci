# Moteur d'empreintes : vérification en lecture seule (étape 5a, accord explicite de Papa, 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21`, PR #101 (brouillon). Tête attendue : le commit
`isa(fp-engine): ISC-16, écart accepté (décision Papa 2026-12-24, option A)`, dont le parent est `0705c2d`. ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`, feature F0.

Tu tiens **un seul** des trois rôles (relecture de code, sécurité ou audit). Juge par toi-même : les preuves ci-dessous
disent où regarder, elles ne valent pas ton verdict. Si le code ou une sortie les contredit, bloque et montre-le.

## Interdits
Lecture seule : aucune modification du code, de l'ISA ou du carry, aucune case cochée, aucun commit, push ou merge.
Aucun secret, IP, e-mail, chemin audio ni titre dans ta sortie : seulement des chiffres agrégés. L'audio reste sur la
machine. N'ouvre pas `tools/annotation-clips`, `tools/engine-bench`, ni `models.txt`.

## 1. Active Rust avant tout test
Sans `cargo`, 12 tests du moteur sont **sautés** et la suite paraît verte à tort. Commence par :

```
command -v cargo rustc || { export RUSTUP_HOME=/home/runner/.rustup; export PATH="/home/runner/.cargo/bin:$PATH"; }
cargo --version && rustc --version
```

Si `cargo` ou `rustc` manque encore : écris `{"status":"fail"}` avec « Rust absent, moteur non vérifié ». Ne rends jamais
un PASS sur des tests sautés faute de Rust.

## 2. Contrôles à rejouer, une fois chacun
Une commande muette 360 s est coupée : lance les longues en arrière-plan vers un fichier et affiche l'avancement toutes les 60 s.

- Depuis `engine/` : `cargo fmt --all -- --check` ; `cargo clippy --all-targets -- -D warnings` ; `cargo test --all`
  (attendu 42 et 1 passés, 1 ignoré).
- Depuis `api/` : `uv sync`, puis `uv run pytest ../engine/tests -q -rs`. Attendu **43 passés, 1 sauté**. Le seul saut admis
  est `test_index_perf.py` (ISC-4), qui exige 8 cœurs. Tout saut « cargo/rustc absent » = fail.
- Ne relance pas les bancs complets de 10 000 et 100 000 extraits : ils sont prouvés plus bas et ne tiennent pas dans ton temps.
  Un petit sondage sur le corpus (`$CORPUS_DIR`) est permis, en le nommant comme tel.

## 3. Preuves officielles (runs de LordThiouk/lifeos-ci)
Les mesures ont été faites sur `9f78f19`. Depuis, `engine/` n'a changé que par deux commentaires de `config.rs` (`891b09b` et
`97e955c`), binaire identique octet pour octet (rustc 1.100.1) ; les autres commits ne touchent que l'ISA et les signatures.
Vérifie-le : `git diff 9f78f19 HEAD --stat`, puis `git diff 9f78f19 HEAD -- engine`.

| Run | Ce qu'il prouve |
|---|---|
| 51525175240 | 13 mesures vertes sur `9f78f19`. Le run est marqué annulé : un seul job (ISC-10) était bloqué sur l'installation de ffmpeg. |
| 51528413973 | ISC-10 rejoué : 98,92 %. |
| 51613573531 | Job `qualite` vert sur `891b09b` : fmt, clippy, ruff, tests Rust, 43 tests moteur passés et 1 sauté, 1665 tests API passés et 38 sautés. L'autre job (`identite`) a été annulé, bloqué sur ffmpeg : il ne prouve rien. |
| 51619027300 | 22 preuves et A1 à A4 écrites dans l'ISA par l'outil officiel. |
| 51650288835 | Sur `97e955c`, job `qualite` : fmt, clippy, ruff, 42 et 1 tests Rust, 43 tests moteur (1 sauté), 1665 tests API (38 sautés). Job `binaire` : binaire identique sur `9f78f19`, `2d4aab7` et `97e955c`. |
| 51651947920 | 26 preuves ré-ancrées sur `97e955c`. |

Chiffres : ISC-1 98,92 % (seuil 97) ; ISC-2 0 faux positif sur 100 000 hors les 85 rediffusions confirmées par Papa, et
0,085 % avec elles (borne haute 0,1018 %, au-dessus de 0,1 %) ; ISC-8 94,96 % et 96,48 % (seuil 85) ; ISC-9 0,03 % à 0 dB,
mesure publiée sans seuil ; ISC-11 99,76 % et 99,73 % (seuil 95) ; ISC-16 : tableau du point 4 ; ISC-18 6 paires par pic ; ISC-19 4 pics par trame.

## 4. Points déjà tranchés par Papa, à lire avant de bloquer
- **ISC-12** : reportée en phase 2, non cochée. Son absence n'est pas un motif de blocage.
- **ISC-13** : la sonde choisit 0,036383, le moteur garde 0,107969, plus strict. Écart connu, noté dans l'ISA et accepté.
  Un audit précédent avait trouvé un second commentaire faux (doc du champ `score_threshold`), corrigé en `97e955c` : vérifie que
  plus aucun commentaire d'`engine/` n'annonce 100 % de rappel pour ce seuil.
- **ISC-16** : écart accepté par Papa le 2026-12-24 (option A, notée dans Decisions). Le « 0 match partiel » n'est pas tenu à la
  lettre, et la sonde ne contrôle que le rappel. Sur 10 000 extraits par condition (run 51525175240) : décalage de 1 s, 9 892 bons
  et 11 faux ; vitesse -1 %, 9 976 bons et 0 faux ; vitesse +1 %, 9 973 bons et 1 faux. Le signal propre donne déjà 12 faux
  (ISC-1). Cet écart connu n'est pas un motif de blocage ; des chiffres faux ou un écart différent en seraient un.
- **ISC-4** : non rejouable ici (4 cœurs). Mesurée par Nix sur 8 cœurs, 200 requêtes : 42,1 / 42,8 / 43,5 s (seuil 60) et
  p95 11,8 / 10,9 / 11,2 ms (seuil 200). Sous forte charge extérieure : 66,9 / 68,0 / 63,3 s, donc au-dessus. C'est noté dans l'ISA.
- **ISC-2** : la règle qui écarte les rediffusions confirmées est une décision de Papa ; les deux chiffres sont publiés.
- **A1 (clean-room)** : comparaison isolée faite par Nix contre acr-senegal `a779b59` : 0 fichier, bloc, table, binaire ou
  mention en commun. Tu n'as pas acr-senegal : contrôle seulement qu'`engine/` n'en porte aucune trace, et dis-le ainsi.
- **ISC-23** : comparaison faite à part par Nix, faux positifs de simhash sur un échantillon de 10 000 seulement.

## 5. Ce que chaque rôle regarde
- **Relecture de code** : le code tient-il ce que disent les ISC cochées ? Tests qui ne prouvent rien, erreurs avalées, cas limites.
- **Sécurité (Silas)** : lecture de l'index et des entrées audio (fichiers tronqués ou hostiles, tailles, `unsafe`, memmap),
  absence de réseau, licences, secrets.
- **Audit (Forge)** : chaque preuve citée correspond-elle à son critère et à son seuil ? Cherche le critère coché à tort.

Bloque seulement pour un défaut réel de ce périmètre, avec fichier, ligne et preuve. Le reste va en « remarques ».

## 6. Verdict
Écris `/tmp/task_done.md`. Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis : versions de cargo et rustc ;
sorties finales des tests (passés, sautés avec raison) ; points bloquants ; remarques ; **PROUVÉ par moi** séparé de
**PAS VÉRIFIÉ par moi**. Puis arrête-toi.
