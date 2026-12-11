/** Sous-ensemble minimal : parseScopeTag (même sémantique que LifeOS IsaFeatures.ts). */
const SCOPE_TAG_RE = /\[scope:\s*([A-Za-z0-9_-]+)\s*(?:[—–-]\s*([^\]]*))?\]/i;
const SCOPE_KINDS = new Set(["human", "phase-2", "deferred"]);
export type BuildScopeKind = "human" | "phase-2" | "deferred";
export function parseScopeTag(text: string): { kind: BuildScopeKind; reason: string } | { invalid: true } | null {
  const m = SCOPE_TAG_RE.exec(text);
  if (!m) return null;
  const kind = m[1]!.toLowerCase();
  const reason = (m[2] ?? "").trim();
  if (!SCOPE_KINDS.has(kind) || reason.length < 3) return { invalid: true };
  return { kind: kind as BuildScopeKind, reason };
}
