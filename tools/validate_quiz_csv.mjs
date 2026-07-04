#!/usr/bin/env node
/**
 * Validate edu-rpg lesson gate CSV packs.
 * Run: node tools/validate_quiz_csv.mjs [path]
 */
import { readFileSync, existsSync } from "fs";
import { join, dirname } from "path";
import { fileURLToPath } from "url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const defaultPath = join(root, "content", "curriculum", "foundations", "harbor_pack.csv");
const csvPath = process.argv[2] ? join(process.cwd(), process.argv[2]) : defaultPath;

const REQUIRED = [
  "id", "age_band", "subject", "region",
  "prompt_ko", "prompt_en",
  "choice_1_ko", "choice_1_en", "choice_1_correct",
  "choice_2_ko", "choice_2_en", "choice_2_correct",
  "hint_ko", "hint_en", "explanation_ko", "explanation_en",
  "scaffold_type", "reward_type", "reward_value", "gate_visual",
];

const BANDS = new Set(["foundations", "explorers", "adventurers", "kinder", "elementary_low", "elementary_high"]);
const SCAFFOLDS = new Set(["none", "count_objects", "highlight", "slow_pace", "worked_example"]);
const REWARDS = new Set(["world_unlock", "companion", "item", "stars"]);

function parseCsv(text) {
  const rows = [];
  let row = [];
  let cell = "";
  let inQ = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (inQ) {
      if (ch === '"' && text[i + 1] === '"') { cell += '"'; i++; }
      else if (ch === '"') inQ = false;
      else cell += ch;
    } else if (ch === '"') inQ = true;
    else if (ch === ",") { row.push(cell); cell = ""; }
    else if (ch === "\n" || ch === "\r") {
      if (ch === "\r" && text[i + 1] === "\n") i++;
      row.push(cell);
      if (row.some((c) => c.length > 0)) rows.push(row);
      row = []; cell = "";
    } else cell += ch;
  }
  if (cell.length || row.length) { row.push(cell); rows.push(row); }
  return rows;
}

function truthy(v) {
  return ["true", "1", "yes"].includes(String(v).trim().toLowerCase());
}

if (!existsSync(csvPath)) {
  console.error("FAIL: missing CSV at", csvPath);
  process.exit(1);
}

const rows = parseCsv(readFileSync(csvPath, "utf8").trim());
if (rows.length < 2) {
  console.error("FAIL: empty or header-only CSV");
  process.exit(1);
}

const header = rows[0];
const missingCols = REQUIRED.filter((c) => !header.includes(c));
if (missingCols.length) {
  console.error("FAIL: missing columns:", missingCols.join(", "));
  process.exit(1);
}

const idx = Object.fromEntries(header.map((h, i) => [h, i]));
let errors = 0;
const seen = new Set();

for (let r = 1; r < rows.length; r++) {
  const row = rows[r];
  if (!row.some((c) => c.trim().length)) continue;
  const id = row[idx.id]?.trim();
  if (!id) { console.error(`line ${r + 1}: missing id`); errors++; continue; }
  if (seen.has(id)) { console.error(`line ${r + 1}: duplicate id ${id}`); errors++; }
  seen.add(id);

  const band = row[idx.age_band]?.trim().toLowerCase();
  if (!BANDS.has(band)) { console.error(`line ${r + 1}: invalid age_band ${band}`); errors++; }

  const scaffold = row[idx.scaffold_type]?.trim().toLowerCase();
  if (!SCAFFOLDS.has(scaffold)) { console.error(`line ${r + 1}: invalid scaffold_type ${scaffold}`); errors++; }

  const reward = row[idx.reward_type]?.trim().toLowerCase();
  if (!REWARDS.has(reward)) { console.error(`line ${r + 1}: invalid reward_type ${reward}`); errors++; }

  for (const field of ["hint_ko", "hint_en", "explanation_ko", "explanation_en", "prompt_ko", "prompt_en"]) {
    if (!row[idx[field]]?.trim()) {
      console.error(`line ${r + 1}: empty ${field} on ${id}`);
      errors++;
    }
  }

  let correctCount = 0;
  let choiceCount = 0;
  for (let n = 1; n <= 4; n++) {
    const ko = row[idx[`choice_${n}_ko`]]?.trim();
    if (!ko) continue;
    choiceCount++;
    if (truthy(row[idx[`choice_${n}_correct`]])) correctCount++;
  }
  if (choiceCount < 2) { console.error(`line ${r + 1}: ${id} needs >=2 choices`); errors++; }
  if (correctCount !== 1) { console.error(`line ${r + 1}: ${id} needs exactly 1 correct choice`); errors++; }
}

if (errors) {
  console.error(`FAIL: ${errors} validation error(s) in ${csvPath}`);
  process.exit(1);
}

console.log(`OK: ${seen.size} lesson gates validated in ${csvPath}`);