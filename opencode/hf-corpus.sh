#!/usr/bin/env bash
# Corpus Hugging Face privé, téléchargé AVANT l'agent, jeton isolé (générique).
#
#   hf-corpus.sh check                     valide les entrées seules (aucun réseau, aucun fichier lu)
#   hf-corpus.sh fetch <racine> <liste> <dest>
#       <racine> : dépôt cible déjà extrait ; <liste> : chemin RELATIF, dans <racine>, d'un fichier
#       listant (un par ligne) les chemins du dataset à télécharger ; <dest> : dossier de sortie.
#
# Environnement :
#   CORPUS_REPO          dataset HF « propriétaire/nom » (obligatoire si une liste est demandée)
#   HF_TOKEN             jeton de lecture HF (obligatoire) : n'existe que dans CE processus
#   HF_CORPUS_MAX_FILES  plafond de fichiers (défaut 400)
#   HF_CORPUS_PYTHON     interpréteur déjà prêt (tests) : saute la création du venv et le pip install
#
# Règles : aucun nom de produit ni de dataset en dur ; jamais de jeton ni de nom de fichier dans les
# logs (publics) : seuls le nombre de fichiers et la taille totale sont affichés ; liste assainie
# (chemins relatifs, sans « .. », sans caractère de contrôle, doublons retirés).
set -euo pipefail
set +x

fail() { echo "::error::$1"; exit 1; }

usage() {
  echo "usage: hf-corpus.sh check | fetch <racine> <liste> <dest>" >&2
  exit 64
}

# Entrées communes : corpus_repo (propriétaire/nom) + jeton présent. Message sans valeur de secret.
check_inputs() {
  [ -n "${CORPUS_REPO:-}" ] \
    || fail "hf_corpus demandé mais corpus_repo vide (dataset HF « propriétaire/nom » requis)"
  [[ "$CORPUS_REPO" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] \
    || fail "corpus_repo invalide (attendu « propriétaire/nom », lettres, chiffres, . _ -)"
  [ -n "${HF_TOKEN:-}" ] \
    || fail "hf_corpus demandé mais secret HF_TOKEN absent (à créer dans les secrets du dépôt)"
}

# Chemin de liste : relatif, sans « .. », caractères sûrs.
check_list_path() {
  local p=$1
  [ -n "$p" ] || fail "hf_corpus vide"
  [[ "$p" != /* && "$p" != *..* ]] || fail "hf_corpus invalide (chemin relatif, sans ..)"
  [[ "$p" =~ ^[A-Za-z0-9._/-]+$ ]] \
    || fail "hf_corpus invalide (caractères admis : lettres, chiffres, . _ / -)"
}

cmd_check() {
  check_inputs
  [ -z "${HF_CORPUS_LIST:-}" ] || check_list_path "$HF_CORPUS_LIST"
  echo "corpus : entrées valides (dataset renseigné, jeton présent)"
}

cmd_fetch() {
  [ "$#" -eq 3 ] || usage
  local root_in=$1 list_rel=$2 dest=$3
  check_inputs
  check_list_path "$list_rel"
  local root list
  root=$(realpath -e "$root_in") || fail "racine du dépôt cible introuvable"
  list=$(realpath -e "$root/$list_rel" 2>/dev/null) || fail "hf_corpus : fichier introuvable sur la branche testée"
  case "$list" in "$root"/*) ;; *) fail "hf_corpus : chemin hors du dépôt cible" ;; esac
  [ -f "$list" ] || fail "hf_corpus : ce n'est pas un fichier"

  rm -rf "$dest"; mkdir -p "$dest"
  local list_out="${dest}.list"
  LIST_FILE="$list" LIST_OUT="$list_out" MAX_FILES="${HF_CORPUS_MAX_FILES:-400}" python3 - <<'PY'
import os
import sys
from pathlib import Path

max_files = int(os.environ["MAX_FILES"])
src = Path(os.environ["LIST_FILE"])
out = Path(os.environ["LIST_OUT"])
paths, seen, bad = [], set(), []
for n, raw in enumerate(src.read_text(encoding="utf-8", errors="strict").splitlines(), 1):
    line = raw.strip()
    if not line:
        continue
    if line.startswith("/"):
        bad.append(f"ligne {n} : chemin absolu interdit")
        continue
    if ".." in line.split("/"):
        bad.append(f"ligne {n} : '..' interdit")
        continue
    if "\\" in line or any(ord(c) < 32 for c in line):
        bad.append(f"ligne {n} : caractère interdit")
        continue
    if line not in seen:
        seen.add(line)
        paths.append(line)
if bad:
    for m in bad[:20]:
        print(f"::error::hf_corpus invalide : {m}")
    print(f"::error::hf_corpus invalide : {len(bad)} ligne(s) refusée(s)")
    sys.exit(1)
if not paths:
    print("::error::hf_corpus : liste vide (aucun fichier à télécharger)")
    sys.exit(1)
if len(paths) > max_files:
    print(f"::error::hf_corpus : {len(paths)} fichiers, plafond {max_files}")
    sys.exit(1)
out.write_text("\n".join(paths) + "\n", encoding="utf-8")
os.chmod(out, 0o600)
print(f"hf_corpus : {len(paths)} fichier(s) validé(s)")
PY

  local py="${HF_CORPUS_PYTHON:-}"
  if [ -z "$py" ]; then
    local venv="${dest}.venv"
    rm -rf "$venv"
    python3 -m venv "$venv" >/dev/null
    "$venv/bin/python" -m pip install --quiet --disable-pip-version-check \
      "huggingface_hub==0.26.2" >/dev/null
    py="$venv/bin/python"
  fi

  # Téléchargement : sortie intégralement masquée (aucun nom de fichier dans les logs publics).
  # Seul le code de sortie remonte ; le détail reste dans un fichier éphémère détruit ensuite.
  local fetch_log="${dest}.fetch.log" rc=0
  LIST_FILE="$list_out" DEST="$dest" HF_REPO="$CORPUS_REPO" HF_TOKEN="$HF_TOKEN" \
    "$py" - >"$fetch_log" 2>&1 <<'PY' || rc=$?
import os
from pathlib import Path
from huggingface_hub import hf_hub_download

dest = Path(os.environ["DEST"])
names = [l for l in Path(os.environ["LIST_FILE"]).read_text(encoding="utf-8").splitlines() if l]
for name in names:
    hf_hub_download(
        repo_id=os.environ["HF_REPO"],
        repo_type="dataset",
        filename=name,
        local_dir=str(dest),
        token=os.environ["HF_TOKEN"],
    )
total = sum(
    p.stat().st_size
    for p in dest.rglob("*")
    if p.is_file() and p.relative_to(dest).parts[0] != ".cache"
)
Path(os.environ["DEST"] + ".summary").write_text(f"{len(names)} {total}\n", encoding="utf-8")
PY
  shred -u "$fetch_log" "$list_out" 2>/dev/null || rm -f "$fetch_log" "$list_out"
  if [ "$rc" -ne 0 ]; then
    fail "téléchargement du corpus HF échoué (code $rc ; détail masqué, logs publics)"
  fi
  local nfiles nbytes
  read -r nfiles nbytes < "$dest.summary" || fail "résumé du corpus illisible"
  rm -f "$dest.summary"
  case "$nfiles" in ''|*[!0-9]*) fail "résumé du corpus illisible" ;; esac
  case "$nbytes" in ''|*[!0-9]*) fail "résumé du corpus illisible" ;; esac
  echo "Corpus HF prêt : ${nfiles} fichier(s), ${nbytes} octets"
}

[ "$#" -ge 1 ] || usage
sub=$1; shift
case "$sub" in
  check) cmd_check "$@" ;;
  fetch) cmd_fetch "$@" ;;
  *) usage ;;
esac
