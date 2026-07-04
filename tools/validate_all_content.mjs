#!/usr/bin/env node
import { readdirSync, existsSync } from "fs";
import { join, dirname, relative } from "path";
import { fileURLToPath } from "url";
import { spawnSync } from "child_process";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const dirs = [
  join(root, "content", "curriculum", "foundations"),
  join(root, "content", "curriculum", "explorers"),
  join(root, "content", "curriculum", "adventurers"),
];

let failed = 0;
let total = 0;
for (const dir of dirs) {
  if (!existsSync(dir)) continue;
  for (const name of readdirSync(dir)) {
    if (!name.endsWith(".csv")) continue;
    total++;
    const full = join(dir, name);
    const rel = relative(root, full).replace(/\\/g, "/");
    const res = spawnSync("node", ["tools/validate_quiz_csv.mjs", rel], { cwd: root, stdio: "inherit" });
    if (res.status !== 0) failed++;
  }
}
if (failed) {
  console.error(`FAIL: ${failed} pack(s) invalid`);
  process.exit(1);
}
console.log(`OK: validated ${total} curriculum pack(s)`);