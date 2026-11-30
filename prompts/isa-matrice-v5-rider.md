# Tâche : appliquer la matrice de preuves v5 (OK Papa 30/11) aux ISA — rider

Règles strictes :
- Tu modifies UNIQUEMENT les ISA listées ci-dessous, et UNIQUEMENT via ISATool.ts (le `LIFEOS/TOOLS/ISATool.ts` du clone lifeos de référence, lancé avec `bun`). Aucune édition à la main, aucun autre fichier, aucun code.
- Applique les opérations dans l'ordre, telles quelles, sans reformuler ni ajouter quoi que ce soit. Les textes `--old`, `--new`, `--evidence` sont à passer à l'identique (attention aux retours à la ligne dans `--new`).
- Avant les opérations, lance `bun <ISATool> verify <ISA>`. S'il échoue, NE FAIS RIEN et arrête-toi en écrivant l'erreur exacte dans le rapport.
- Après chaque human-tick, lance `human-verify` sur le même ISC. À la fin, `verify` doit passer.
- Recherches : exclure node_modules, .git, build, dist. Pas plus de 2 recherches vides.
- Un seul commit `chore(isa): matrice v5 rider` sur la branche courante. Jamais main/master, jamais de force-push.
- Rapport final : pour chaque opération, OK ou l'erreur exacte, puis la ligne `progress:` finale de chaque ISA.

## ISA : `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`

Opérations (JSON exact, un objet par opération ; `op` donne la commande ISATool, les autres clés sont les options `--clé`) :

```json
[
 {
  "op": "replace",
  "old": "- [ ] ISC-50: Avant tout code : captures « avant » des écrans login/OTP du Rider et du Driver identifient l'écran exact ; si l'écran diffère de l'hypothèse de Decisions, Papa est consulté. [app: Rider+Driver · classe: nouvelle fonctionnalité · preuve: captures émulateur + ligne Decisions]",
  "new": "- [ ] ISC-50: Avant tout code : captures « avant » des écrans login/OTP du Rider et du Driver identifient l'écran exact ; si l'écran diffère de l'hypothèse de Decisions, Papa est consulté. [app: Rider+Driver · classe: nouvelle fonctionnalité · preuve: captures émulateur + ligne Decisions] [scope:human — captures avant absentes, écran identifié sur capture actuelle]\n- [ ] ISC-50.1: Sur l'écran du code OTP, le numéro est masqué sur la bonne plage : +221777777777 garde 13 caractères avec les chiffres du milieu cachés (aujourd'hui MyUtils.maskSensitiveInformation donne +2217******7777777). [app: Rider · classe: correctif dû · preuve: flutter test rouge puis vert sur util.dart] (after: ISC-50)"
 },
 {
  "op": "human-tick",
  "isc": "ISC-50",
  "evidence": "Papa 30/11 : écran lib/presentation/screens/auth/sms_verification_page/sms_verification_screen.dart identifié, identique dans Rider et Driver, capture de référence IMG_6301 (iPhone) ; captures avant absentes"
 }
]
```

Pour `human-tick`, ajoute `--by "Papa Diop"`.

## ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`

Opérations (JSON exact, un objet par opération ; `op` donne la commande ISATool, les autres clés sont les options `--clé`) :

```json
[
 {
  "op": "replace",
  "old": "- [ ] ISC-F4-20: Compteur x/N mis à jour dès chaque stop confirmé — sur course 2 stops RUNNING : après markStopCompleted(stop 1) l écran rend « 1/2 arrêt terminé » (MyStrings.stopsProgressSingular), après stop 2 « 2/2 arrêts terminés » puis bannière « En route vers <destination> » (currentLeg fallback) ; rendu existant ride_details_bottom_sheet_widget.dart l.57-98 FIGÉ par test, aucune réécriture UI. Falsifier: compteur absent ou attend l arrivée, ou rendu modifié. Verifier class: test (flutter test widget, _pumpSheet). (after: ISC-F4-19)",
  "new": "- ISC-F4-20: SUPERSÉDÉ par ISC-F4-22, décision Papa 27/11 22:12 (compteur x/N retiré) — Compteur x/N mis à jour dès chaque stop confirmé — sur course 2 stops RUNNING : après markStopCompleted(stop 1) l écran rend « 1/2 arrêt terminé » (MyStrings.stopsProgressSingular), après stop 2 « 2/2 arrêts terminés » puis bannière « En route vers <destination> » (currentLeg fallback) ; rendu existant ride_details_bottom_sheet_widget.dart l.57-98 FIGÉ par test, aucune réécriture UI. Falsifier: compteur absent ou attend l arrivée, ou rendu modifié. Verifier class: test (flutter test widget, _pumpSheet). (after: ISC-F4-19)"
 },
 {
  "op": "replace",
  "old": "- [ ] ISC-F4-26: RETIRÉ, décision Papa 27/11 — écran course = main, sans bouton message ; tuile notes conservée (F4-25). [app: Rider · classe: retiré · preuve: décision Papa 27/11]",
  "new": "- ISC-F4-26: RETIRÉ, décision Papa 27/11 — écran course = main, sans bouton message ; tuile notes conservée (F4-25). [app: Rider · classe: retiré · preuve: décision Papa 27/11]"
 }
]
```

Pour `human-tick`, ajoute `--by "Papa Diop"`.

