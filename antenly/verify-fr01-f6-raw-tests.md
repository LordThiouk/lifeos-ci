# Verify F6 — antenly fr-01 (PR #53) — tests rejoués dans le job

verify-test-cmd: python3 -m venv /tmp/vt && /tmp/vt/bin/pip install -q "fastapi>=0.115" "pg8000>=1.31.6" "boto3>=1.44.1" "pytest>=8" "httpx>=0.27" "numpy>=2.4.6" "jsonschema>=4.26.0" && PYTHONPATH=api/src /tmp/vt/bin/python -m pytest api/tests/ingest/test_ingest_scripts.py api/tests/ingest/test_worker_v2_unit.py -v

## Consigne

- Lecture seule : ne modifie rien, ne committe rien.
- Exécute TOI-MÊME dans ce job, depuis la racine du dépôt, exactement la commande `verify-test-cmd` ci-dessus
  et colle sa sortie BRUTE (ligne « test session starts », lignes PASSED/FAILED, résumé « N passed ») dans /tmp/task_done.md.
- Tests visés : api/tests/ingest/test_ingest_scripts.py lignes 1164 à 1323 (audit_gaps --probes, source_probe)
  et api/tests/ingest/test_worker_v2_unit.py lignes 673 et 704 (bascule d'URL au stall, restart_exhausted).
- Vérifie que le code correspondant existe : scripts/ingest/source_probe.py (process séparé du worker),
  scripts/ingest/audit_gaps.py (--probes : trou >300 s imputé source seulement si sonde injoignable 100 % du trou ;
  reprise ≤300 s ; rc≠0 sinon), scripts/ingest/worker_v2/runtime.py (stall → URL suivante, backoff+jitter, restart_exhausted).
- Seuils 300 s / 24 h inchangés ; aucun ID de chaîne ni URL métier en dur.
- Ne coche, n'exclus et ne modifie aucune ISC. ISC-3 et ISC-5 restent ouvertes (attendu).
- Sans sortie brute pytest, ou avec un test FAILED : verdict BLOCK.

## Fin

/tmp/task_done.md : 1re ligne {"status":"pass"} ou {"status":"fail"}, puis fichier:ligne et la sortie brute pytest.
