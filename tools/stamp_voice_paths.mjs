#!/usr/bin/env node
/**
 * Fill empty voice_ko / voice_en columns with standard audio/tts paths.
 */
import { readdirSync, readFileSync, writeFileSync, existsSync } from "fs";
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

function serializeCsv(rows) {
  return rows
    .map((row) =>
      row
        .map((cell) => {
          const s = String(cell ?? "");
          if (s.includes(",") || s.includes('"') || s.includes("\n")) {
            return `"${s.replace(/"/g, '""')}"`;
          }
          return s;
        })
        .join(","),
    )
    .join("\n") + "\n";
}

let stamped = 0;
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
    if (koIdx < 0 || enIdx < 0 || idIdx < 0) continue;
    for (let i = 1; i < rows.length; i++) {
      const row = rows[i];
      const id = row[idIdx]?.trim();
      if (!id) continue;
      if (!row[koIdx]?.trim()) {
        row[koIdx] = `audio/tts/ko-KR/${id}.ogg`;
        stamped++;
      }
      if (!row[enIdx]?.trim()) {
        row[enIdx] = `audio/tts/en-US/${id}.ogg`;
        stamped++;
      }
    }
    writeFileSync(path, serializeCsv(rows));
    console.log(`OK: stamped ${path}`);
  }
}
console.log(`Stamped ${stamped} voice path(s)`);