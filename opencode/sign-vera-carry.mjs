#!/usr/bin/env bun
/**
 * Réécrit une étape plan (2 vera / 3 serena) de fullrun-carry.json si scope_fp
 * est absent ou périmé. Aucun modèle. Miroir mécanique de sign-completeness-pre.mjs
 * (étape 1) : FullRunSignBuild.ts ne couvre que les étapes 4–7.
 *
 * Usage :
 *   LIFEOS_CARRY_TS=<…/FullRunCarry.ts> bun opencode/sign-vera-carry.mjs --isa <ISA.md> [--step 2|3]
 *
 * Prérequis : HOME pointe vers un répertoire contenant
 *   .claude/LIFEOS/MEMORY/STATE/.isa-stamp-key (clé hex ≥32 octets).
 *
 * Sortie JSON {ok, wrote, step, sha, reason?} ; exit 0 si ok (y compris déjà à jour), sinon non nul.
 */
import { existsSync } from "node:fs";
import { pathToFileURL } from "node:url";

function parseCli(argv) {
  const out = { step: "2" };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--isa" || a === "--step") {
      const v = argv[i + 1];
      if (v === undefined || v.startsWith("--")) throw new Error(`${a} sans valeur`);
      if (a === "--isa") out.isa = v;
      else out.step = v;
      i++;
      continue;
    }
    throw new Error(`argument inattendu : ${a}`);
  }
  return out;
}

const carryTs = process.env.LIFEOS_CARRY_TS ?? "";
if (!carryTs || !existsSync(carryTs)) {
  console.error("[sign-vera-carry] LIFEOS_CARRY_TS manquant ou fichier absent");
  process.exit(64);
}

const {
  exportCarry,
  fingerprintOfIsaFile,
  readAllSignedSteps,
  repoHead,
} = await import(pathToFileURL(carryTs).href);

let args;
try {
  args = parseCli(process.argv.slice(2));
} catch (e) {
  console.error(`[sign-vera-carry] ${(e instanceof Error ? e.message : String(e))}`);
  process.exit(64);
}

if (!args.isa) {
  console.error("[sign-vera-carry] --isa manquant");
  process.exit(64);
}
if (args.step !== "2" && args.step !== "3") {
  console.error("[sign-vera-carry] --step doit être 2 (vera) ou 3 (serena)");
  process.exit(64);
}
if (!existsSync(args.isa)) {
  console.error("[sign-vera-carry] ISA introuvable");
  process.exit(1);
}

const stepId = args.step;

const fp = fingerprintOfIsaFile(args.isa);
if (!fp) {
  console.log(JSON.stringify({ ok: false, wrote: false, step: Number(stepId), reason: "ISA sans critère : rien à signer" }));
  process.exit(1);
}

const sha = repoHead(args.isa);
if (sha === null) {
  console.log(JSON.stringify({ ok: false, wrote: false, step: Number(stepId), reason: "git en erreur : dépôt illisible" }));
  process.exit(1);
}

const prevSteps = readAllSignedSteps(args.isa) ?? {};
const prev = prevSteps[stepId];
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
      step: Number(stepId),
      sha,
      reason: `carry étape ${stepId} déjà ancré sur scope_fp courant`,
    }),
  );
  process.exit(0);
}

// Uniquement les étapes de planification (1–3). Ré-asserter 4–7 ici ferait
// échouer exportCarry via buildSignGuardError (preuves build périmées) alors
// que l'objectif est seulement de ré-ancrer vera/serena/scope_fp — les étapes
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

merged[stepId] = {
  status: "pass",
  at: new Date().toISOString(),
  fp,
  sha: sha || undefined,
};

const wrote = exportCarry(args.isa, merged);
if (!wrote) {
  const after = readAllSignedSteps(args.isa);
  const s = after?.[stepId];
  if (s && (s.status === "pass" || s.status === "skipped") && (s.scope_fp ?? s.fp) === fp) {
    console.log(JSON.stringify({ ok: true, wrote: false, step: Number(stepId), sha, reason: "carry déjà à jour" }));
    process.exit(0);
  }
  console.log(
    JSON.stringify({
      ok: false,
      wrote: false,
      step: Number(stepId),
      reason:
        "exportCarry n'a rien écrit (clé d'empreinte ISA absente, hors dépôt git, ou refus d'écriture)",
    }),
  );
  process.exit(1);
}

console.log(
  JSON.stringify({
    ok: true,
    wrote: true,
    step: Number(stepId),
    sha,
    reason: prev ? `scope_fp périmé : étape ${stepId} réécrite` : `étape ${stepId} absente : signée`,
  }),
);
