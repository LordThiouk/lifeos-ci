import { spawnSync } from "node:child_process";
import { dirname } from "node:path";
export function headShort(isaPath: string): string | null {
  const r = spawnSync("git", ["-C", dirname(isaPath), "rev-parse", "--short=7", "HEAD"], { encoding: "utf8" });
  const out = (r.stdout ?? "").trim();
  return (r.status ?? 1) === 0 && /^[0-9a-f]{7,40}$/.test(out) ? out : null;
}
