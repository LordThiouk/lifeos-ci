# Antenly, catalogue de référence : rejouer les preuves et mettre l'ISA à jour (Papa, 2026-12-25)

Dépôt antenly, branche `isa/reference-catalog-2026-12-25` (PR #103), tête de code `aa9c7fc`. ISA : `MEMORY/WORK/2026-11-02-reference-catalog/ISA.md`. Étape **build**, agent Forge seul.

Le code est fini : dix défauts d'audit corrigés, index acoustique permanent ajouté. **Tu n'écris pas de code.** Tu es en écriture pour une seule chose : l'ISA, par `ISATool.ts`. Ta mission : relire, rejouer les preuves pour de vrai, cocher ce qui est prouvé, décocher ce qui ne l'est pas.

## 1. Préparer (moins de 10 minutes)

- Moteur : `cd engine && cargo build --release > /tmp/build.log 2>&1`.
- `CORPUS_DIR` est déjà posé (audio réel, lecture seule).
- **ClickHouse réel** : pas de docker, pas de sudo. Écris ce script dans `/tmp/ch.sh` (jamais dans le dépôt) et lance `ANTENLY_REPO=$PWD bash /tmp/ch.sh` depuis la racine du dépôt. Il a été essayé tel quel : 6 secondes, 5 tables à la fin.

```bash
set -euo pipefail
V=24.8.14.39; D=/tmp/ch-preuve; U=https://github.com/ClickHouse/ClickHouse/releases/download/v$V-lts
mkdir -p $D/data $D/tmp; cd $D
[ -x $D/clickhouse ] || {
  for f in clickhouse-common-static-$V-amd64.tgz clickhouse-common-static-$V-amd64.tgz.sha512; do curl -fsSL --retry 3 -o $f $U/$f; done
  sha512sum -c clickhouse-common-static-$V-amd64.tgz.sha512
  tar xzf clickhouse-common-static-$V-amd64.tgz --strip-components=3 -C $D clickhouse-common-static-$V/usr/bin/clickhouse
  mv bin/clickhouse clickhouse 2>/dev/null || true; rm -f *.tgz
}
export CLICKHOUSE_PASSWORD=$(head -c 12 /dev/urandom | od -An -tx1 | tr -d ' \n')
cat > config.xml <<X
<clickhouse><logger><level>warning</level><log>$D/ch.log</log></logger><http_port>18123</http_port><tcp_port>19000</tcp_port><listen_host>127.0.0.1</listen_host><path>$D/data/</path><tmp_path>$D/tmp/</tmp_path><mark_cache_size>268435456</mark_cache_size><max_server_memory_usage>2000000000</max_server_memory_usage>
<users><antenly><password>$CLICKHOUSE_PASSWORD</password><networks><ip>127.0.0.1</ip></networks><profile>default</profile><quota>default</quota><access_management>1</access_management></antenly></users><profiles><default/></profiles><quotas><default/></quotas></clickhouse>
X
nohup ./clickhouse server --config-file=config.xml > out.log 2>&1 &
c() { ./clickhouse client --port 19000 --user antenly --password "$CLICKHOUSE_PASSWORD" "$@"; }
for i in $(seq 30); do c -q 'SELECT 1' >/dev/null 2>&1 && break; sleep 1; done
c -q 'CREATE DATABASE IF NOT EXISTS antenly'
for f in "$ANTENLY_REPO"/migrations/clickhouse/*.sql; do c --database antenly --multiquery < "$f"; done
printf 'export ANTENLY_CLICKHOUSE_PROOF=1 CLICKHOUSE_HTTP_PORT=18123 CLICKHOUSE_PASSWORD=%s\n' "$CLICKHOUSE_PASSWORD" > $D/env
c --database antenly -q 'SHOW TABLES' | wc -l
```

Ensuite, avant chaque pytest : `. /tmp/ch-preuve/env`. N'affiche jamais ce fichier. Vérifie d'abord avec `uv run pytest tests/catalog/test_detection_clickhouse.py -q -rs` : **0 sauté** attendu.

## 2. Rejouer, dans `api`

Une commande par critère, sortie dans `/tmp/<critère>.log`, code de sortie lu. **Un test sauté ne prouve rien** : utilise `-rs` et compte les sautés.

| Critère | Tests (`uv run pytest … -q -rs`, chemins sous `tests/`) |
|---|---|
| ISC-2 | `catalog/test_id_immutability.py` |
| ISC-3 | `catalog/test_isrc_unique.py` |
| ISC-4 | `catalog/test_provenance.py` |
| ISC-6 | `catalog/test_fingerprint_presence.py` |
| ISC-7 | `catalog/test_merge_review.py catalog/test_audit_ten_points.py security/test_role_codes.py` |
| ISC-8 | `catalog/test_content_dedup.py catalog/test_detection_clickhouse.py catalog/test_audit_ten_points.py catalog/test_acoustic_index.py` |
| ISC-9 | `catalog/test_write_persistence.py` |
| ISC-10 | `catalog/test_metadata_schema.py` |
| ISC-11 | `uv run python -m antenly_api.catalog storage_cost --hours=1 --project=3000000` : code 0, `proves_isc11=true`, `source=real-corpus` |
| ISC-12 | `catalog/test_source_policy.py catalog/test_importers_audit_fixes.py catalog/test_audit_ten_points.py` |
| ISC-14 | `catalog/test_identifier_attachment.py catalog/test_detection_clickhouse.py` |

Puis `uv run ruff check src tests`, `cd ../engine && cargo test --release`, et la suite complète `uv run pytest tests -q -rs`. Elle dure environ 6 minutes : lance-la en arrière-plan avec une ligne de progression par minute, car 360 s sans sortie te font couper.

Un échec est déjà connu : `tests/ingest/test_worker_v2_realtime.py::test_worker_v2_realtime_60s_clock_hb_costs` échouait 3 fois sur 3 sur `main` pur, sur une autre machine. S'il échoue ici, dis-le ; il ne concerne aucun critère de cette ISA.

## 3. Relire

Pour chaque critère, lis son intitulé, son `check` et son `threshold`, puis le test : prouve-t-il vraiment ce seuil ? Exemples : ISC-8 exige 1 000 diffusions sans double ligne dans une vraie base ; ISC-14 exige l'identifiant sur 100 % des détections et aucune réécriture d'historique. Lis aussi `git diff 636b978f..aa9c7fc` avec un œil adverse : sécurité, isolation entre clients, faux résultat silencieux.

Un défaut trouvé se **signale** dans `task_done.md` (fichier, ligne, scénario). Tu ne le corriges pas, et tu décoches le critère qu'il touche.

## 4. Mettre l'ISA à jour

Toujours : `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts tick MEMORY/WORK/2026-11-02-reference-catalog/ISA.md --isc ISC-N --evidence "<commande> -> <résultat exact>, 0 sauté (HEAD <sha court>)"`.

- Recoche **chaque** critère prouvé, même déjà coché : les anciennes preuves portent un SHA périmé et la signature serait refusée.
- Un critère déjà coché que tu ne peux pas reprouver : `untick --isc ISC-N --reason "…"`.
- **ISC-1, ISC-5 et ISC-13 restent ouverts** : il manque les vraies données (100 000 œuvres importées, titres du corpus annotés, seuils mbalax et wolof). Ne les coche pas, même si une commande rend 0. Le banc de 100 000 empreintes fabriquées ne prouve pas ISC-1.
- A1 à A5 : ne les coche pas. Indique seulement dans `task_done.md` quel test couvre chacun.
- Au moindre doute, ne coche pas. Aucune phrase de preuve recopiée d'un ancien run.

## Interdits

- Aucune modification hors `ISA.md`. Ni code, ni test, ni migration, ni `fullrun-carry.json`, `.fullrun`, `models.txt`, `tools/annotation-clips`, `tools/engine-bench`, `fr-01`, `fr-04`. Avant de finir, `git status --short` ne montre que l'ISA ou rien.
- Jamais d'édition manuelle d'`ISA.md`, aucun changement d'intitulé, `phase` inchangée. Tu ne signes rien : le harnais signe l'étape 4 après toi.
- Aucun verify, max, complete, merge ni push. Aucun workflow lancé. Jamais `reset`, `rebase`, `stash` ni `commit --amend`.
- Journaux publics : chiffres agrégés seulement. Jamais de titre, nom de fichier audio, URL, jeton, mot de passe, IP ni e-mail.
- Aucun envoi ni téléchargement, sauf ClickHouse ci-dessus et les dépendances déjà verrouillées du projet.

## Dernier acte

Commit de l'ISA, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`, message `chore(catalog): preuves ISC rejouées sur aa9c7fc`. Puis `/tmp/task_done.md`, écrit une seule fois.

**La toute première ligne est exactement `{"status":"pass"}`**, sans titre ni ligne vide avant, si les preuves ont été rejouées et l'ISA mise à jour (des critères ouverts ne sont pas un échec). Sinon exactement `{"status":"fail"}`. Un titre Markdown en première ligne fait échouer tout le run.

Ensuite : liste des critères cochés avec commande et résultat, liste des critères ouverts avec la raison, totaux des suites (passés, échoués, sautés), défauts trouvés à la relecture, tests couvrant A1 à A5. Vérifie avec `head -1 /tmp/task_done.md`, puis arrête-toi.
