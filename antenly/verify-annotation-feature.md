# Verify annotation F0 — lecture seule (Nix 2026-12-10 12:50 Dakar)

Branche `isa/annotation-close-2026-11-26` @ `6e471a429a0a2896369e59a523e730d33286cdc9` (ne pas modifier cette tête).
ISA `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.
Vérifie **seulement la feature F0** (passée au workflow).
Rôle = celui du workflow (code-review, Forge audit ou Silas).
Lecture seule. Écris seulement `/tmp/task_done.md`.
`phase: complete` n'est pas une preuve. Ne fais pas close.
ISC-6 et ISC-10 = phase 2 : ce ne sont pas des échecs.
ISC-32, ISC-43, ISC-47 = validation humaine Papa : laisse-les vides, ce ne sont pas des échecs de cette revue.
Ne signe pas l'étape 5. Ne relance pas Max F9.

## Rôle (obligatoire — un PASS tests-only est refusé)
- **code-review** : lis le code de F0 ; juge s'il est bien écrit ; rapporte défauts de qualité, pattern ou régression avec **fichier, ligne et gravité**. Section `## Code review` + verdict explicite.
- **Forge audit** : audite le code (honnêteté ISA / preuves), **pas un compte de tests**. Dis si le code est bien écrit, avec preuve. Section `## Forge audit` + verdict.
- **Silas** : sécurité — secrets, chemins, entrées, dépendances, API. Dis si le code est sécurisé. Critique/élevé non corrigé = fail. Sécurité non revue = pas un PASS. Section `## Sécurité` + verdict.

Les tests de la feature peuvent soutenir une preuve, mais ne suffisent jamais seuls pour un PASS.
Première ligne : {"status":"pass"} ou {"status":"fail"}.
Puis le **contenu complet** de la revue (pas seulement pass/fail).
