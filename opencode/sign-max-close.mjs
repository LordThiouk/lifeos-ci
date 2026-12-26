#!/usr/bin/env bun
/**
 * Lecture des preuves LifeOS pour sign-max-close.sh. N'écrit et ne signe rien.
 *
 *   LIFEOS_TOOLS=<…/LIFEOS/TOOLS> bun opencode/sign-max-close.mjs <commande> --isa <ISA.md> [options]
 *     prove  --target 6|7 [--feature F1+F2]   chaque étape avant <target> a une preuve signée valable
 *     signed --step 6|7                       cette étape est déjà signée pour l'état actuel
 *     fresh  --sha <40 hex>                   aucun code n'a changé entre ce commit et HEAD
 *     close                                   complétude LifeOS, jugée comme si la phase était `complete`
 *
 * proveStart est appelé directement : FullRunPreflight accepte tout quand l'ISA est déjà
 * `phase: complete`, ce qui ne prouverait rien ici.
 * Code 0 = oui, 1 = non (raison sur stderr), 2 = usage ou LifeOS incompatible.
 */
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join, resolve } from "node:path";
import { spawnSync } from "node:child_process";

const die = (msg, code = 2) => {
  console.error(`sign-max-close : ${msg}`);
  process.exit(code);
};
const [cmd, ...rest] = process.argv.slice(2);
const opt = {};
for (let i = 0; i < rest.length; i += 2) {
  if (!/^--(isa|target|feature|step|sha)$/.test(rest[i]) || rest[i + 1] === undefined) die(`option invalide : ${rest[i]}`);
  opt[rest[i].slice(2)] = rest[i + 1];
}
const tools = process.env.LIFEOS_TOOLS;
if (!tools || !opt.isa) die("LIFEOS_TOOLS et --isa requis");
const isa = resolve(opt.isa);

const load = async (file, names) => {
  const mod = await import(join(tools, file)).catch((e) => die(`${file} illisible : ${e.message}`));
  for (const n of names) if (typeof mod[n] !== "function") die(`${file} sans ${n} : version de LifeOS incompatible`);
  return mod;
};
const stale = async (sha) => {
  const g = await load("FullRunBuildGuard.ts", ["codeScope", "codeChangedSince"]);
  const scope = g.codeScope(isa);
  if (!scope) return "hors dépôt git";
  if (!/^[0-9a-f]{40}$/.test(sha ?? "")) return "commit absent ou invalide";
  if (spawnSync("git", ["-C", scope.root, "merge-base", "--is-ancestor", sha, "HEAD"]).status !== 0) {
    return "commit hors de l'historique de la branche";
  }
  return g.codeChangedSince(scope.root, sha, scope.exclude) === false ? null : "du code a changé depuis ce commit";
};

if (cmd === "prove") {
  const target = Number(opt.target);
  if (target !== 6 && target !== 7) die("--target 6 ou 7");
  const { proveStart } = await load("FullRunCarry.ts", ["proveStart"]);
  const r = proveStart(isa, target, opt.feature ? { featureId: opt.feature } : {});
  if (r.start !== target) die(`preuve signée insuffisante : ${r.reasons.join(" ; ")}`, 1);
} else if (cmd === "signed") {
  const c = await load("FullRunCarry.ts", ["readAllSignedSteps", "fingerprintOfIsaFile", "progressFingerprintOfIsaFile"]);
  const rec = c.readAllSignedSteps(isa)?.[opt.step];
  if (!rec || rec.status !== "pass") die(`étape ${opt.step} non signée`, 1);
  if ((rec.scope_fp ?? rec.fp) !== c.fingerprintOfIsaFile(isa)) die("signature d'un autre périmètre", 1);
  if (rec.progress_fp !== c.progressFingerprintOfIsaFile(isa)) die("signature d'un autre état des cases", 1);
  const why = await stale(rec.sha);
  if (why) die(why, 1);
} else if (cmd === "fresh") {
  const why = await stale(opt.sha);
  if (why) die(why, 1);
} else if (cmd === "close") {
  const { checkCompleteness } = await load("CheckCompleteness.ts", ["checkCompleteness"]);
  // Certaines règles LifeOS ne bloquent qu'une fois la phase posée : on juge une copie en `complete`.
  const tmp = mkdtempSync(join(tmpdir(), "close-"));
  try {
    const copy = join(tmp, basename(dirname(isa)), basename(isa));
    mkdirSync(dirname(copy));
    const text = readFileSync(isa, "utf8");
    if (!/^phase:.*$/m.test(text)) die("ISA sans phase", 1);
    writeFileSync(copy, text.replace(/^phase:.*$/m, "phase: complete"));
    const rep = checkCompleteness(copy, true);
    if (rep.status !== "pass" || rep.isagate?.blocks) {
      const gaps = rep.gaps.filter((g) => g.severity === "hard").map((g) => `${g.section}: ${g.reason}`);
      die(`complétude refusée : ${gaps.join(" ; ")}`, 1);
    }
  } finally {
    rmSync(tmp, { recursive: true, force: true });
  }
} else die("commande inconnue");
