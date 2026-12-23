#!/usr/bin/env bash
# Tests locaux de la réconciliation de branche avant push (opencode/push-branch.sh), sur de vrais
# dépôts git temporaires, sans réseau :
#  1. avance rapide simple ;
#  2. rebase propre (le commit distant reste ancêtre, aucune fusion) ;
#  3. sauvegarde automatique poussée puis `reset --soft` et nouveaux commits sur les mêmes lignes :
#     arbre final de l'agent intact, tous ses commits présents à distance, aucun force-push ;
#  4. même chose avec `commit --amend` ;
#  5. commit étranger en conflit : rien d'écrasé, branche de secours créée, code de sortie non nul ;
#  6. commit étranger dont le message imite `wip(autosave)` : traité comme étranger ;
#  7. secret détecté : aucun push, secours compris ;
#  8. clé ISA dans les commits : secours bloqué aussi ;
#  9. sauvegarde poussée puis retirée par l'agent (rebase propre possible) : pas de rebase,
#     arbre final de l'agent poussé tel quel, sauvegarde conservée comme ancêtre ;
# 10. sauvegarde de ce run ET commit étranger sur un autre fichier, tous deux seulement sur le
#     distant : rebase, commit étranger conservé.
#   opencode/tests/push-branch-test.sh
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
gl=$(find_gitleaks "$tmp") || ko "gitleaks introuvable"
PB="$here/push-branch.sh"
[ -f "$PB" ] || ko "push-branch.sh absent : la réconciliation de branche n'existe pas encore"
guard="$here/lifeos-guard.sh"
backup="rescue/testjob-42"

d=""; remote=""; work=""; state=""; base=""; out=""; rc=0

setup() { # $1 = cas
  d="$tmp/$1"; mkdir -p "$d"
  remote="$d/remote.git"; git init -q --bare "$remote"
  work="$d/work"; git init -q -b feat/test "$work"
  git -C "$work" config user.name Test; git -C "$work" config user.email test@example.invalid
  printf 'ligne 1\nligne 2\nligne 3\n' > "$work/f.txt"
  git -C "$work" add f.txt; git -C "$work" commit -qm base
  git -C "$work" push -q "$remote" HEAD:refs/heads/feat/test
  git -C "$remote" symbolic-ref HEAD refs/heads/feat/test
  base=$(git -C "$work" rev-parse HEAD)
  state="$d/state"; mkdir -p "$state"
  out="$d/out.txt"
}

commit_line() { # $1 = 2e ligne, $2 = message
  printf 'ligne 1\n%s\nligne 3\n' "$1" > "$work/f.txt"
  git -C "$work" add f.txt; git -C "$work" commit -qm "$2"
}

other_push() { # $1 = fichier, $2 = contenu, $3 = message : commit d'une autre personne, poussé
  local o="$d/other"
  rm -rf "$o"; git clone -q "$remote" "$o"
  git -C "$o" config user.name Autre; git -C "$o" config user.email autre@example.invalid
  git -C "$o" checkout -q -B feat/test origin/feat/test
  printf '%s\n' "$2" > "$o/$1"
  git -C "$o" add "$1"; git -C "$o" commit -qm "$3"
  git -C "$o" push -q origin feat/test
  git -C "$o" rev-parse HEAD
}

autosave_push() { # simule le démon : commit wip(autosave) puis push et état WIP_STATE
  local a
  printf 'sauvegarde\n' > "$work/wip.txt"
  git -C "$work" add wip.txt; git -C "$work" commit -qm "wip(autosave): arbre de travail"
  a=$(git -C "$work" rev-parse HEAD)
  git -C "$work" push -q "$remote" HEAD:refs/heads/feat/test
  printf '%s\n' "$a" > "$state/pushed"
  printf '%s\n' "$a" >> "$state/pushed.log"
}

rewrite_agent() { # $1 = 2e ligne, $2 = message : l'agent réécrit son historique local
  git -C "$work" reset -q --soft "$base"
  commit_line "$1" "$2"
}

pb() {
  rc=0
  bash "$PB" --repo "$work" --branch feat/test --base "$base" --remote "file://$remote" \
    --state-dir "$state" --backup-branch "$backup" --repo-name testrepo \
    --guard "$guard" --gitleaks "$gl" "$@" > "$out" 2>&1 || rc=$?
}

remote_tip() { git -C "$remote" rev-parse refs/heads/feat/test; }

# --- 1. avance rapide simple -------------------------------------------------------------------
setup ff
commit_line "ligne 2 agent" "agent: modification"
h=$(git -C "$work" rev-parse HEAD)
pb
[ "$rc" -eq 0 ] || ko "1. code $rc : $(cat "$out")"
[ "$(remote_tip)" = "$h" ] || ko "1. le commit de l'agent n'est pas sur le distant"
ok "1. avance rapide simple : commit de l'agent poussé"

# --- 2. rebase propre : le commit distant reste ancêtre, aucune fusion --------------------------
setup rebase
r1=$(other_push g.txt "distant" "distant: autre fichier")
commit_line "ligne 2 agent" "agent: autre zone"
pb
[ "$rc" -eq 0 ] || ko "2. code $rc : $(cat "$out")"
rt=$(remote_tip)
git -C "$remote" merge-base --is-ancestor "$r1" "$rt" || ko "2. le commit distant n'est plus ancêtre"
grep -qx "agent: autre zone" < <(git -C "$remote" log --format=%s "$rt") || ko "2. commit de l'agent absent du distant"
[ "$(git -C "$remote" rev-list --count --merges "$base..$rt")" = 0 ] || ko "2. rebase attendu, fusion trouvée"
ok "2. rebase propre : commit distant conservé, commit de l'agent poussé sans fusion"

# --- 3. reset --soft après une sauvegarde poussée : rien de perdu, pas de force -----------------
setup reset
commit_line "ligne 2 agent v1" "agent: c1"
autosave_push
a1=$(git -C "$work" rev-parse HEAD)
rewrite_agent "ligne 2 agent v2" "agent: c2"
c2=$(git -C "$work" rev-parse HEAD)
tree2=$(git -C "$work" rev-parse 'HEAD^{tree}')
pb
[ "$rc" -eq 0 ] || ko "3. code $rc : $(cat "$out")"
rt=$(remote_tip)
[ "$(git -C "$remote" rev-parse "$rt^{tree}")" = "$tree2" ] || ko "3. arbre final de l'agent altéré"
git -C "$remote" cat-file -e "$c2^{commit}" 2>/dev/null || ko "3. commit de l'agent absent du distant"
git -C "$remote" merge-base --is-ancestor "$a1" "$rt" || ko "3. historique sauvegardé perdu ou force-push"
grep -qx "wip(autosave): arbre de travail" < <(git -C "$remote" log --format=%s) || ko "3. sauvegarde invisible"
ok "3. reset --soft : arbre final intact, commits agent et sauvegarde conservés, sans force"

# --- 4. commit --amend après une sauvegarde poussée : même garantie ----------------------------
setup amend
commit_line "ligne 2 agent v1" "agent: c1"
autosave_push
a1=$(git -C "$work" rev-parse HEAD)
git -C "$work" reset -q --soft HEAD~1
printf 'ligne 1\nligne 2 agent v2\nligne 3\n' > "$work/f.txt"
git -C "$work" add f.txt
git -C "$work" commit -q --amend -m "agent: c2 amendé"
c2=$(git -C "$work" rev-parse HEAD)
tree2=$(git -C "$work" rev-parse 'HEAD^{tree}')
pb
[ "$rc" -eq 0 ] || ko "4. code $rc : $(cat "$out")"
rt=$(remote_tip)
[ "$(git -C "$remote" rev-parse "$rt^{tree}")" = "$tree2" ] || ko "4. arbre final de l'agent altéré"
git -C "$remote" cat-file -e "$c2^{commit}" 2>/dev/null || ko "4. commit de l'agent absent du distant"
git -C "$remote" merge-base --is-ancestor "$a1" "$rt" || ko "4. historique sauvegardé perdu ou force-push"
ok "4. commit --amend : arbre final intact, commits agent et sauvegarde conservés, sans force"

# --- 5. commit étranger en conflit : secours, rien d'écrasé, code non nul ----------------------
setup foreign
commit_line "ligne 2 agent v1" "agent: c1"
autosave_push
rewrite_agent "ligne 2 agent v2" "agent: c2"
f1=$(other_push f.txt "ligne 1
distant autre run
ligne 3" "distant: autre run")
h=$(git -C "$work" rev-parse HEAD)
pb
[ "$rc" -ne 0 ] || ko "5. conflit étranger accepté (code 0)"
[ "$(remote_tip)" = "$f1" ] || ko "5. le distant a été écrasé"
[ "$(git -C "$remote" rev-parse -q --verify "refs/heads/$backup")" = "$h" ] || ko "5. branche de secours absente ou incohérente"
ok "5. commit étranger : rien d'écrasé, branche de secours créée, code non nul"

# --- 6. message imité : la preuve vient de l'état du démon, jamais du message ------------------
setup imite
commit_line "ligne 2 agent v1" "agent: c1"
autosave_push
rewrite_agent "ligne 2 agent v2" "agent: c2"
f1=$(other_push f.txt "ligne 1
distant autre run
ligne 3" "wip(autosave): arbre de travail")
pb
[ "$rc" -ne 0 ] || ko "6. un message imité a suffi pour une fusion"
[ "$(remote_tip)" = "$f1" ] || ko "6. le distant a été écrasé"
git -C "$remote" rev-parse -q --verify "refs/heads/$backup" >/dev/null || ko "6. branche de secours absente"
ok "6. message imitant wip(autosave) : traité comme étranger"

# --- 7. secret dans les commits de l'agent : aucun push, secours compris -----------------------
setup secret
sec=$(fake_ghp)
f1=$(other_push f.txt "ligne 1
distant autre run
ligne 3" "distant: autre run")
printf 'ligne 1\nexport GITHUB_TOKEN=%s\nligne 3\n' "$sec" > "$work/f.txt"
git -C "$work" add f.txt; git -C "$work" commit -qm "agent: jeton"
pb
[ "$rc" -ne 0 ] || ko "7. un secret a été accepté (code 0)"
[ "$(remote_tip)" = "$f1" ] || ko "7. le distant a bougé"
git -C "$remote" rev-parse -q --verify "refs/heads/$backup" >/dev/null && ko "7. branche de secours poussée malgré le secret"
grep -qaF -- "$sec" "$out" && ko "7. valeur du secret dans la sortie"
[ -e "$work/f.txt" ] || ko "7. fichier qui fuit supprimé de l'arbre"
ok "7. secret détecté : aucun push, secours compris, valeur jamais affichée"

# --- 8. clé ISA dans les commits : le secours est bloqué aussi ---------------------------------
setup cle
key=$(rand_alnum 64)
printf '%s' "$key" > "$d/isa.key"
f1=$(other_push f.txt "ligne 1
distant autre run
ligne 3" "distant: autre run")
printf 'ligne 1\nempreinte %s\nligne 3\n' "$key" > "$work/f.txt"
git -C "$work" add f.txt; git -C "$work" commit -qm "agent: empreinte"
pb --isa-key-file "$d/isa.key"
[ "$rc" -ne 0 ] || ko "8. la clé ISA a été acceptée (code 0)"
[ "$(remote_tip)" = "$f1" ] || ko "8. le distant a bougé"
git -C "$remote" rev-parse -q --verify "refs/heads/$backup" >/dev/null && ko "8. branche de secours poussée malgré la clé ISA"
grep -qaF -- "$key" "$out" && ko "8. clé ISA dans la sortie"
ok "8. clé ISA détectée : aucun push, secours bloqué, clé jamais affichée"

# --- 9. sauvegarde retirée par l'agent : le rebase serait propre, l'arbre de l'agent fait foi -----
setup retrait
autosave_push
a1=$(git -C "$work" rev-parse HEAD)
git -C "$work" reset -q --soft "$base"
git -C "$work" rm -q -f wip.txt
printf 'ligne 1\nligne 2 agent v2\nligne 3\n' > "$work/f.txt"
git -C "$work" add f.txt
git -C "$work" commit -qm "agent: c2"
c2=$(git -C "$work" rev-parse HEAD)
tree2=$(git -C "$work" rev-parse 'HEAD^{tree}')
git -C "$work" cat-file -e "$c2:wip.txt" 2>/dev/null && ko "9. wip.txt encore présent dans l'arbre de l'agent"
copy="$d/copie"
git clone -q --no-hardlinks "$work" "$copy"
git -C "$copy" config user.name Test; git -C "$copy" config user.email test@example.invalid
git -C "$copy" config commit.gpgsign false
git -C "$copy" fetch -q "$remote" "+refs/heads/feat/test:refs/remotes/orig/feat/test"
git -C "$copy" rebase -q refs/remotes/orig/feat/test || ko "9. le rebase aurait dû être propre (scénario invalide)"
git -C "$copy" cat-file -e "HEAD:wip.txt" 2>/dev/null || ko "9. le rebase propre aurait dû réintroduire wip.txt (scénario invalide)"
pb
[ "$rc" -eq 0 ] || ko "9. code $rc : $(cat "$out")"
rt=$(remote_tip)
[ "$(git -C "$remote" rev-parse "$rt^{tree}")" = "$tree2" ] || ko "9. l'arbre poussé diffère de celui de l'agent"
git -C "$remote" cat-file -e "$rt:wip.txt" 2>/dev/null && ko "9. wip.txt réintroduit à distance"
git -C "$remote" cat-file -e "$c2^{commit}" 2>/dev/null || ko "9. commit de l'agent absent sous son SHA d'origine"
git -C "$remote" merge-base --is-ancestor "$a1" "$rt" || ko "9. la sauvegarde du run n'est plus ancêtre du distant"
ok "9. sauvegarde retirée : pas de rebase, arbre de l'agent poussé tel quel, sauvegarde ancêtre"

# --- 10. sauvegarde du run ET commit étranger sur un autre fichier, seulement sur le distant ----
setup mixte
autosave_push
a1=$(git -C "$work" rev-parse HEAD)
f1=$(other_push g.txt "étranger" "distant: autre fichier")
git -C "$work" reset -q --soft "$base"
git -C "$work" rm -q -f wip.txt
printf 'ligne 1\nligne 2 agent v2\nligne 3\n' > "$work/f.txt"
git -C "$work" add f.txt
git -C "$work" commit -qm "agent: c2"
pb
[ "$rc" -eq 0 ] || ko "10. code $rc : $(cat "$out")"
rt=$(remote_tip)
git -C "$remote" merge-base --is-ancestor "$f1" "$rt" || ko "10. commit étranger perdu"
git -C "$remote" merge-base --is-ancestor "$a1" "$rt" || ko "10. sauvegarde du run perdue"
git -C "$remote" cat-file -e "$rt:g.txt" 2>/dev/null || ko "10. fichier du commit étranger absent"
grep -qx "agent: c2" < <(git -C "$remote" log --format=%s "$rt") || ko "10. commit de l'agent absent du distant"
ok "10. sauvegarde et commit étranger : rebase, commit étranger conservé"

echo "PASS push-branch : avance rapide, rebase, reset --soft, amend, étranger, message imité, secret, clé ISA, sauvegarde retirée, sauvegarde et étranger"
