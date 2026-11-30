# Tâche : appliquer la matrice de preuves v5 (OK Papa 30/11) aux ISA — driver

Règles strictes :
- Tu modifies UNIQUEMENT les ISA listées ci-dessous, et UNIQUEMENT via ISATool.ts (le `LIFEOS/TOOLS/ISATool.ts` du clone lifeos de référence, lancé avec `bun`). Aucune édition à la main, aucun autre fichier, aucun code.
- Applique les opérations dans l'ordre, telles quelles, sans reformuler ni ajouter quoi que ce soit. Les textes `--old`, `--new`, `--evidence` sont à passer à l'identique (attention aux retours à la ligne dans `--new`).
- Avant les opérations, lance `bun <ISATool> verify <ISA>`. S'il échoue, NE FAIS RIEN et arrête-toi en écrivant l'erreur exacte dans le rapport.
- Après chaque human-tick, lance `human-verify` sur le même ISC. À la fin, `verify` doit passer.
- Recherches : exclure node_modules, .git, build, dist. Pas plus de 2 recherches vides.
- Un seul commit `chore(isa): matrice v5 driver` sur la branche courante. Jamais main/master, jamais de force-push.
- Rapport final : pour chaque opération, OK ou l'erreur exacte, puis la ligne `progress:` finale de chaque ISA.

## ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`

Opérations (JSON exact, un objet par opération ; `op` donne la commande ISATool, les autres clés sont les options `--clé`) :

```json
[
 {
  "op": "replace",
  "old": "- - [ ] ISC-10.3:",
  "new": "- ISC-10.3:"
 },
 {
  "op": "replace",
  "old": "- [ ] ISC-50: Avant tout code : captures « avant » des écrans login/OTP du Rider et du Driver identifient l'écran exact ; si l'écran diffère de l'hypothèse de Decisions, Papa est consulté. [app: Rider+Driver · classe: nouvelle fonctionnalité · preuve: captures émulateur + ligne Decisions]",
  "new": "- [ ] ISC-50: Avant tout code : captures « avant » des écrans login/OTP du Rider et du Driver identifient l'écran exact ; si l'écran diffère de l'hypothèse de Decisions, Papa est consulté. [app: Rider+Driver · classe: nouvelle fonctionnalité · preuve: captures émulateur + ligne Decisions] [scope:human — captures avant absentes, écran identifié sur capture actuelle]\n- [ ] ISC-50.1: Sur l'écran du code OTP, le numéro est masqué sur la bonne plage : +221777777777 garde 13 caractères avec les chiffres du milieu cachés (aujourd'hui MyUtils.maskSensitiveInformation donne +2217******7777777). [app: Driver · classe: correctif dû · preuve: flutter test rouge puis vert sur util.dart] (after: ISC-50)"
 },
 {
  "op": "human-tick",
  "isc": "ISC-50",
  "evidence": "Papa 30/11 : écran lib/presentation/screens/auth/sms_verification_page/sms_verification_screen.dart identifié, identique dans Rider et Driver, capture de référence IMG_6301 (iPhone) ; captures avant absentes"
 }
]
```

Pour `human-tick`, ajoute `--by "Papa Diop"`.

