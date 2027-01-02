#!/usr/bin/env bun
/**
 * Signe l'étape 1 (completeness_pre) du fullrun-carry.json via FullRunCarry.exportCarry
 * du lifeos cloné. Aucun modèle. FullRunSignBuild.ts ne couvre que les étapes 4–7.
 *
 * Usage :
 *   LIFEOS_CARRY_TS=<…/FullRunCarry.ts> bun opencode/sign-completeness-pre.mjs --isa <ISA.md>
 *
 * Prérequis : HOME pointe vers un répertoire contenant
 *   .claude/LIFEOS/MEMORY/STATE/.isa-stamp-key (clé hex ≥32 octets).
 *
 * Sortie JSON {ok, wrote, step, sha, reason?} ; exit 0 si ok, sinon non nul.
 */
import { existsSync } from "node:fs";
import { pathToFileURL } from "node:url";

function parseCli(argv) {
  const out = {};
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a !== "--isa") throw new Error(`argument inattendu : ${a}`);
    const v = argv[i + 1];
    if (v === undefined || v.startsWith("--")) throw new Error(`${a} sans valeur`);
    out.isa = v;
    i++;
  }
  return out;
}

const carryTs = process.env.LIFEOS_CARRY_TS ?? "";
if (!carryTs || !existsSync(carryTs)) {
  console.error("[sign-completeness-pre] LIFEOS_CARRY_TS manquant ou fichier absent");
  process.exit(64);
}

const {
  buildSignGuardError,
  exportCarry,
  fingerprintOfIsaFile,
  readAllSignedSteps,
  repoHead,
} = await import(pathToFileURL(carryTs).href);

let args;
try {
  args = parseCli(process.argv.slice(2));
} catch (e) {
  console.error(`[sign-completeness-pre] ${(e instanceof Error ? e.message : String(e))}`);
  process.exit(64);
}

if (!args.isa) {
  console.error("[sign-completeness-pre] --isa manquant");
  process.exit(64);
}
if (!existsSync(args.isa)) {
  console.error("[sign-completeness-pre] ISA introuvable");
  process.exit(1);
}

const fp = fingerprintOfIsaFile(args.isa);
if (!fp) {
  console.log(JSON.stringify({ ok: false, wrote: false, step: 1, reason: "ISA sans critère : rien à signer" }));
  process.exit(1);
}

const sha = repoHead(args.isa);
if (sha === null) {
  console.log(JSON.stringify({ ok: false, wrote: false, step: 1, reason: "git en erreur : dépôt illisible" }));
  process.exit(1);
}

const prevSteps = readAllSignedSteps(args.isa) ?? {};
const prev = prevSteps["1"];
const prevFp = prev ? (prev.scope_fp ?? prev.fp) : undefined;
const prevOk =
  prev &&
  (prev.status === "pass" || prev.status === "skipped") &&
  prevFp === fp;

if (prevOk) {
  console.log(
    JSON.stringify({
      ok: true,
      wrote: false,
      step: 1,
      sha,
      reason: "carry étape 1 déjà ancrée sur scope_fp courant",
    }),
  );
  process.exit(0);
}

// Uniquement les étapes de planification (1–3). Ré-asserter 4–7 ici ferait
// échouer exportCarry via buildSignGuardError (preuves build périmées) alors
// que l'objectif est seulement de ré-ancrer l'étape 1 / scope_fp — les étapes
// build+ seront re-prouvées plus bas dans la chaîne.
const PLAN_IDS = new Set(["1", "2", "3"]);
const merged = {};
for (const [id, r] of Object.entries(prevSteps)) {
  if (!PLAN_IDS.has(id)) continue;
  merged[id] = {
    status: r.status,
    at: r.at,
    fp: r.scope_fp ?? r.fp,
    ...(r.progress_fp !== undefined ? { progressFp: r.progress_fp } : {}),
    ...(r.progress_by_id !== undefined ? { progressById: r.progress_by_id } : {}),
    ...(r.sha !== undefined ? { sha: r.sha } : {}),
    ...(r.agents !== undefined ? { agents: r.agents } : {}),
    ...(r.criteriaIds !== undefined ? { criteriaIds: r.criteriaIds } : {}),
  };
}

merged["1"] = {
  status: "pass",
  at: new Date().toISOString(),
  fp,
  sha: sha || undefined,
};

const wrote = exportCarry(args.isa, merged);
if (!wrote) {
  // exportCarry renvoie false aussi si le fichier est déjà identique : distinguer via relecture.
  const after = readAllSignedSteps(args.isa);
  const step1 = after?.["1"];
  if (step1 && (step1.status === "pass" || step1.status === "skipped") && (step1.scope_fp ?? step1.fp) === fp) {
    console.log(JSON.stringify({ ok: true, wrote: false, step: 1, sha, reason: "carry déjà à jour" }));
    process.exit(0);
  }
  const buildGuard = typeof buildSignGuardError === "function" ? buildSignGuardError(args.isa) : null;
  console.log(
    JSON.stringify({
      ok: false,
      wrote: false,
      step: 1,
      reason: buildGuard
        ? buildGuard
        : "exportCarry n'a rien écrit (clé d'empreinte ISA absente, hors dépôt git, ou refus d'écriture)",
    }),
  );
  process.exit(1);
}

console.log(JSON.stringify({ ok: true, wrote: true, step: 1, sha }));
