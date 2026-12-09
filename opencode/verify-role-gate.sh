#!/usr/bin/env bash
# Porte de rôle verify (Papa / Nix 2026-12-09) : un PASS qui ne fait que coller
# des tests ne compte plus. code-review et Forge jugent si le code est bien écrit ;
# Silas juge si le code est sécurisé.
#
#   opencode/verify-role-gate.sh --role <code-review|forge-audit|silas> --task-done <fichier>
#
# Sortie : `PASS` (code 0) ou `BLOCK <raison>` (code 1).
set -euo pipefail

role=""
task_done=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --role) role=${2-}; shift 2 ;;
    --task-done) task_done=${2-}; shift 2 ;;
    -h|--help)
      sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) echo "verify-role-gate: option inconnue : $1" >&2; exit 2 ;;
  esac
done

[ -n "$role" ] || { echo "BLOCK role absent"; exit 1; }
[ -n "$task_done" ] && [ -f "$task_done" ] || { echo "BLOCK task_done absent"; exit 1; }

body=$(cat "$task_done")
first=$(printf '%s\n' "$body" | head -n1 | tr -d '\r')
case "$first" in
  '{"status":"pass"}') ;;
  '{"status":"fail"}'|'{"status":"block"}') echo "BLOCK verdict déclaré ${first}"; exit 1 ;;
  *) echo "BLOCK 1re ligne non conforme : ${first:0:80}"; exit 1 ;;
esac

# Corps hors 1re ligne (le rapport).
report=$(printf '%s\n' "$body" | tail -n +2)
# Normalise pour greps robustes (ASCII fold + accents ; tr seul laisse É).
norm=$(printf '%s\n' "$report" | tr '[:upper:]' '[:lower:]' | sed \
  -e 's/à/a/g;s/â/a/g;s/ä/a/g' \
  -e 's/é/e/g;s/è/e/g;s/ê/e/g;s/ë/e/g;s/É/e/g' \
  -e 's/î/i/g;s/ï/i/g' \
  -e 's/ô/o/g;s/ö/o/g' \
  -e 's/ù/u/g;s/û/u/g;s/ü/u/g' \
  -e 's/ç/c/g')

has() { printf '%s\n' "$norm" | grep -Eq "$1"; }

# Un rapport qui ne montre que des tests verts, sans revue de code / sécurité.
tests_only=0
if has 'pytest|phpunit|flutter test|bun test|npm test|cargo test|[0-9]+ passed' \
  && ! has '## (code review|qualite|audit|securite|security|forge)' \
  && ! has 'fichier:|file:|severity|criticite|criticality|finding|defaut'; then
  tests_only=1
fi

case "$role" in
  code-review)
    if ! has '## code review|## qualite'; then
      echo "BLOCK code-review : section ## Code review (ou ## Qualité) manquante — un PASS tests-only est refusé"
      exit 1
    fi
    if ! has 'fichier:|file:|\.dart:|\.ts:|\.tsx:|\.py:|\.php:|\.rs:|\.go:'; then
      echo "BLOCK code-review : aucun défaut ou preuve de lecture nommé avec fichier (et ligne si défaut)"
      exit 1
    fi
    # Gravité FR/EN + libellés [Important]/[Minor] (forme agent fréquente).
    if ! has 'gravite|severity|criticite|criticality|critical|high|medium|low|blocker|majeur|mineur|important|minor|info'; then
      echo "BLOCK code-review : gravité absente (chaque défaut doit porter une gravité)"
      exit 1
    fi
    if ! has 'verdict qualite|code (bien|mal) ecrit|bien ecrit|mal ecrit'; then
      echo "BLOCK code-review : verdict explicite manquant (le code est-il bien écrit ?)"
      exit 1
    fi
    ;;
  forge-audit)
    if ! has '## (forge )?audit|## honnetete'; then
      echo "BLOCK forge-audit : section ## Audit (ou ## Forge audit) manquante — un PASS tests-only est refusé"
      exit 1
    fi
    if ! has 'fichier:|file:|preuve|isc-|case coch|honnet|honest'; then
      echo "BLOCK forge-audit : aucune preuve d'audit du code / de l'ISA (fichier ou critère)"
      exit 1
    fi
    if ! has 'verdict|code (bien|mal) ecrit|bien ecrit|mal ecrit|isa (honnete|malhonnete)'; then
      echo "BLOCK forge-audit : verdict explicite manquant (le code / l'ISA est-il bien écrit ?)"
      exit 1
    fi
    ;;
  silas)
    if ! has '## securite|## security'; then
      echo "BLOCK silas : section ## Sécurité manquante — sans revue sécurité ce n'est pas un PASS"
      exit 1
    fi
    if ! has 'secret|chemin|path|entree|input|dependan|api|auth|injection|ssrf|xss'; then
      echo "BLOCK silas : surfaces de sécurité non nommées (secrets, chemins, entrées, dépendances, API)"
      exit 1
    fi
    if has 'securite non revue|security not reviewed'; then
      echo "BLOCK silas : sécurité non revue — ce n'est pas un PASS"
      exit 1
    fi
    # Finding critique/élevé encore ouvert — ignore les négations (« aucun … non corrigé »).
    # Ne pas matcher le mot isolé « open » (openapi, open source).
    if printf '%s\n' "$norm" \
      | grep -E '(critique|critical|eleve|high).{0,80}(non corrig|non fix|toujours ouvert|still open|unfixed)|(non corrig|non fix|toujours ouvert|still open|unfixed).{0,80}(critique|critical|eleve|high)' \
      | grep -Ev 'aucun|pas de |sans |0 (defaut|probleme|finding|issue)|no (critical|high|elevated)|zero ' \
      | grep -q .; then
      echo "BLOCK silas : problème critique ou élevé non corrigé"
      exit 1
    fi
    if ! has 'verdict securite|code (est |bien )?securise|securise|not secure|non securise'; then
      echo "BLOCK silas : verdict explicite manquant (le code est-il sécurisé ?)"
      exit 1
    fi
    ;;
  *)
    # Rôles hors verify qualité/sécurité : pas de porte supplémentaire.
    echo "PASS"
    exit 0
    ;;
esac

if [ "$tests_only" -eq 1 ]; then
  echo "BLOCK $role : PASS basé seulement sur les tests — refusé (qualité/sécurité non jugées)"
  exit 1
fi

echo "PASS"
exit 0
