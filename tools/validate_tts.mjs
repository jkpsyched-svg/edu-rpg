#!/usr/bin/env node
/**
 * Verify voice_ko / voice_en paths in curriculum CSVs resolve to audio files on disk.
 * Run: node tools/validate_tts.mjs
 */
import { readdirSync, readFileSync, existsSync } from "fs";
import { join, dirname } from "path";
import { fileURLToPath } from "url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const dirs = [
  join(root, "content", "curriculum", "foundations"),
  join(root, "content", "curriculum", "explorers"),
  join(root, "content", "curriculum", "adventurers"),
];

function parseCsv(text) {
  const rows = [];
  let row = [];
  let cell = "";
  let inQuotes = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (inQuotes) {
      if (ch === '"' && text[i + 1] === '"') {
        cell += '"';
        i++;
      } else if (ch === '"') inQuotes = false;
      else cell += ch;
    } else if (ch === '"') inQuotes = true;
    else if (ch === ",") {
      row.push(cell);
      cell = "";
    } else if (ch === "\n" || ch === "\r") {
      if (ch === "\r" && text[i + 1] === "\n") i++;
      row.push(cell);
      if (row.some((c) => c.length > 0)) rows.push(row);
      row = [];
      cell = "";
    } else cell += ch;
  }
  if (cell.length || row.length) {
    row.push(cell);
    rows.push(row);
  }
  return rows;
}

function resolveAudio(relPath) {
  const normalized = relPath.replace(/\\/g, "/").trim();
  if (!normalized) return null;
  const candidates = [
    join(root, normalized),
    join(root, normalized.replace(/\.ogg$/i, ".wav")),
  ];
  for (const p of candidates) {
    if (existsSync(p)) return p;
  }
  return null;
}

let gates = 0;
let missing = 0;
const missingList = [];

for (const dir of dirs) {
  if (!existsSync(dir)) continue;
  for (const name of readdirSync(dir)) {
    if (!name.endsWith(".csv")) continue;
    const path = join(dir, name);
    const rows = parseCsv(readFileSync(path, "utf8"));
    if (rows.length < 2) continue;
    const header = rows[0];
    const koIdx = header.indexOf("voice_ko");
    const enIdx = header.indexOf("voice_en");
    const idIdx = header.indexOf("id");
    if (koIdx < 0 || enIdx < 0 || idIdx < 0) {
      console.error(`FAIL: ${name} missing voice_ko/voice_en/id columns`);
      process.exit(1);
    }
    for (let i = 1; i < rows.length; i++) {
      const row = rows[i];
      const id = row[idIdx]?.trim();
      if (!id) continue;
      gates++;
      for (const [col, idx] of [
        ["voice_ko", koIdx],
        ["voice_en", enIdx],
      ]) {
        const rel = row[idx]?.trim();
        if (!rel) {
          missing++;
          missingList.push(`${id} (${col} empty)`);
          continue;
        }
        if (!resolveAudio(rel)) {
          missing++;
          missingList.push(`${id} (${col}: ${rel})`);
        }
      }
    }
  }
}

if (missing) {
  console.error(`FAIL: ${missing} missing TTS file(s) across ${gates} gates`);
  for (const line of missingList.slice(0, 20)) console.error("  -", line);
  if (missingList.length > 20) console.error(`  ... and ${missingList.length - 20} more`);
  process.exit(1);
}

console.log(`OK: ${gates} gates × 2 locales = ${gates * 2} TTS paths verified`);