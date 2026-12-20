# Serena — re-signature après recadrage de A3 — antenly fr-01 (PR #53), décision de Papa du 2026-12-20

Dépôt antenly, branche `isa/fr-01-vera-2026-11-26` (PR #53), tête attendue `9d40a4ee03ad3f072c5d20be212178394f707c43`. ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Source de vérité : `docs/audit-coverage-2026-11-10.md` > `docs/PRD.md` > ISA.

## Contexte
Le 2026-12-20, sur décision de Papa (12:13 Dakar), le texte de l'anti-critère A3 (hors blocs `### F`, donc global) a été recadré sur l'ingestion live. Ce changement a modifié l'empreinte du scope de l'ISA : les verdicts signés des étapes 2 (vera) et 3 (serena) portent l'ancienne empreinte et la porte revient à vera. Le build (étape 4) a déjà été re-signé sur la nouvelle empreinte. Ta mission est seulement de rejouer ton étape sur l'ISA actuelle et de re-signer.

## Ton rôle : Serena seule
- Relis le plan de build (tâches T1–T14, dépendances, responsables) au regard des critères actuels, y compris A3 recadré. Ne le réécris pas sans nécessité. Vera est déjà re-signée à l'étape 2 (si le carry ne la montre pas `pass`, arrête-toi en fail).
- Écriture ISA uniquement via `bun LIFEOS/TOOLS/ISATool.ts` (jamais d'édition manuelle) ; en pratique aucune écriture ISA n'est attendue. Ne rouvre aucune décision de Papa. Ne tranche rien à sa place.
- AUCUN code applicatif, aucun test modifié. Ne lance ni verify, ni max, ni human-tick. Ne merge pas. Pas de push sur main, pas de force-push.

## 1. Garde-fous de départ
Si la tête n'est pas `9d40a4ee`, ou si `phase` n'est pas `verify`, ou si A1–A6 ne sont pas tous `[x]` : ne rien modifier, écrire `{"status":"fail"}` avec la raison.

## 2. À conserver strictement
- `phase: verify`. JAMAIS `phase: complete`.
- Les 4 signatures HUMAIN de ISC-1, ISC-2, ISC-3, ISC-20 et leurs cases `[x]`, octet pour octet ; ISC-5, ISC-6, ISC-8 restent `[ ]`.
- Les 6 anti-critères A1–A6 restent `[x]`, texte de A3 inchangé. Décision cadence du 2026-12-20 et résumé du soak 24 h v3 intacts.

## 3. Signature de l'étape 3
Si `bun LIFEOS/TOOLS/ISAGate.ts <ISA> --json` donne `blocks: false` : `bun LIFEOS/TOOLS/FullRunPipeline.ts advance --isa <ISA> --step 3 --result pass`, puis commite `fullrun-carry.json` (même dépôt, même branche), auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Pas de git push (le harness pousse). Ne touche pas `.fullrun`.
Si `blocks: true` ou si le plan est réellement incohérent avec l'ISA : ne signe pas, dis exactement ce qui manque.

## 4. Vérifications finales (sorties brutes dans le compte rendu)
- `rg -n '^phase:' <ISA>` → `phase: verify`.
- `git diff --stat 9d40a4ee` : uniquement `fullrun-carry.json` (et éventuellement l'ISA si l'outil l'a estampillée) ; 0 fichier de code.
- Dans `fullrun-carry.json` : le step 3 porte un `scope_fp` égal à celui du step 4 ; les autres étapes ne sont pas dégradées (liste leurs statuts).

## Règles
Aucun secret, jeton, adresse IP ou e-mail dans le code, les logs, l'ISA ou le rapport.

## /tmp/task_done.md (dernier acte, une seule écriture, un seul `>`)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis : SHA, statut des étapes du carry, sorties brutes du §4. Interdit de finir sans ce fichier.
