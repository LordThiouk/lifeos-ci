// HumanTick.ts — coche humaine d'une claim `[scope:human — raison]`, signée HMAC-SHA256.
//
// Extrait de ISATool.ts (revue PR buildGuard/human-tick, déc. 2026) : FullRunBuildGuard.ts doit pouvoir
// reconnaître une coche humaine valide (pour l'exempter de l'exigence `[@sha]`), mais ISATool.ts importe déjà
// `headShort` depuis FullRunBuildGuard.ts — un import retour de FullRunBuildGuard.ts vers ISATool.ts créerait un
// cycle A↔B. Ce module partagé (sans dépendance vers ISATool.ts ni FullRunBuildGuard.ts) est importé par les deux.
//
// Une claim humaine (ratification, acte de Papa) n'est jamais cochée par un agent : `tick` la laisserait passer
// pour une preuve outil. `human-tick` exige la clé ISA_STAMP_KEY dans l'ENVIRONNEMENT (secret du principal ou de
// la CI, jamais lu sur disque) et signe { ISA, claim, justification, auteur, horodatage } en HMAC-SHA256. La ligne
// de Verification porte la signature : `human-verify` (ou verifyHumanTick) la recontrôle. Codes : 3 clé absente ou
// invalide, 4 claim non `[scope:human]`, 1 entrée invalide (claim introuvable, déjà cochée, justification faible).
import { createHmac, timingSafeEqual } from "node:crypto";
import { parseScopeTag } from "./IsaFeatures";

export const HUMAN_TICK_EXIT = { INPUT: 1, NO_KEY: 3, NOT_HUMAN: 4 } as const;

export const escRe = (v: string) => v.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

/** Clé de signature humaine : hex, au moins 32 octets. `null` si absente, `"invalid"` si mal formée. */
export function humanKeyFromEnv(env: Record<string, string | undefined> = process.env): Buffer | null | "invalid" {
  const raw = (env.ISA_STAMP_KEY ?? "").trim();
  if (!raw) return null;
  if (!/^(?:[0-9a-fA-F]{2}){32,}$/.test(raw)) return "invalid";
  return Buffer.from(raw, "hex");
}

/** La claim (ligne `idx`) est-elle `[scope:human — raison]`, sur sa ligne ou dans le titre `###` de son bloc ? */
export function isHumanScoped(lines: string[], idx: number): boolean {
  const own = parseScopeTag(lines[idx]!);
  if (own) return "kind" in own && own.kind === "human";
  for (let i = idx - 1; i >= 0; i--) {
    const l = lines[i]!.trim();
    if (/^```|^~~~/.test(l)) return false; // prudence : jamais de marqueur hérité à travers un bloc de code
    if (/^###\s/.test(l)) { const tag = parseScopeTag(l); return !!tag && "kind" in tag && tag.kind === "human"; }
    if (/^#{1,2}\s/.test(l)) return false;
  }
  return false;
}

export interface HumanTickPayload { v: 1; op: "human-tick"; isa: string; isc: string; claim: string; evidence: string; by: string; at: string }
export const humanSig = (p: HumanTickPayload, k: Buffer) => "hmac-sha256:" + createHmac("sha256", k).update(JSON.stringify(p)).digest("hex");

/** Regex de la ligne de Verification HUMAIN signée pour `isc` (forme seule, ne valide pas la signature). */
export const humanLineRe = (isc: string) =>
  new RegExp(`^- ${escRe(isc)}: HUMAIN — (.+) \\(par ([^,()\\[\\]\\n]{1,60}), (\\d{4}-\\d{2}-\\d{2}T[0-9:.]+Z)\\) \\[human-sig:(hmac-sha256:[0-9a-f]{64})\\]\\s*$`, "m");

export const isaSlug = (t: string, p: string) => {
  const fmEnd = t.match(/^---\n[\s\S]*?\n---/);
  const fm = fmEnd ? fmEnd[0] : "";
  return fm.match(/^slug:\s*(\S+)/m)?.[1] ?? fm.match(/^task:\s*(.+)$/m)?.[1]?.trim() ?? p.split("/").slice(-2, -1)[0] ?? "";
};

/** Recontrôle la coche humaine de `isc` : claim cochée, toujours `[scope:human]`, signature valide pour la clé. */
export function verifyHumanTick(text: string, isc: string, k: Buffer, isaPath = ""): { ok: boolean; reason: string } {
  const lines = text.split("\n");
  const idx = lines.findIndex((l) => new RegExp(`^\\s*- \\[[xX]\\] (?:\\*\\*)?${escRe(isc)}\\b`).test(l));
  if (idx < 0) return { ok: false, reason: `${isc} absente ou non cochée` };
  if (!isHumanScoped(lines, idx)) return { ok: false, reason: `${isc} n'est pas [scope:human — raison]` };
  const m = text.match(humanLineRe(isc));
  if (!m) return { ok: false, reason: `${isc} : aucune ligne de Verification HUMAIN signée` };
  const payload: HumanTickPayload = { v: 1, op: "human-tick", isa: isaSlug(text, isaPath), isc, claim: lines[idx]!.trim(), evidence: m[1]!, by: m[2]!, at: m[3]! };
  const want = Buffer.from(humanSig(payload, k)), got = Buffer.from(m[4]!);
  if (want.length !== got.length || !timingSafeEqual(want, got)) return { ok: false, reason: `${isc} : signature humaine invalide (claim, justification ou clé modifiée)` };
  return { ok: true, reason: `${isc} : coche humaine signée par ${m[2]} le ${m[3]}` };
}
