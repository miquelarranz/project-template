#!/usr/bin/env node
// Checks the README against the project-template standard (docs/readme-standard.md in the template).
// Usage: node scripts/check-readme.mjs [path/to/README.md]
import { readFileSync } from "node:fs";

const required = ["Features", "Quick start", "Documentation", "Decisions", "Template"];
const file = process.argv[2] ?? "README.md";
const errors = [];

let lines;
try {
  lines = readFileSync(file, "utf8").split("\n");
} catch {
  console.error(`README check failed: cannot read ${file}`);
  process.exit(1);
}

// Ignore anything inside code fences.
let fenced = false;
const body = [];
for (const line of lines) {
  if (/^\s*(```|~~~)/.test(line)) {
    fenced = !fenced;
    continue;
  }
  if (!fenced) body.push(line);
}

const h2 = body.filter((l) => /^## /.test(l)).map((l) => l.slice(3).trim());
const firstH2 = body.findIndex((l) => /^## /.test(l));
const intro = firstH2 === -1 ? body : body.slice(0, firstH2);

if (!body.some((l) => /^# \S/.test(l))) errors.push("missing a title (`# Name`)");
if (!intro.some((l) => /!\[[^\]]*\]\([^)]+\)/.test(l))) {
  errors.push("needs at least one screenshot (`![alt](path)`) between the title and the first section");
}
if (h2.some((h) => h.toLowerCase() === "layout")) {
  errors.push("no top-level `## Layout`: put the repo layout in a docs/ page linked from Documentation");
}
let at = 0;
for (const name of required) {
  const i = h2.indexOf(name, at);
  if (i === -1) {
    errors.push(h2.includes(name) ? `\`## ${name}\` is out of order` : `missing \`## ${name}\``);
  } else {
    at = i + 1;
  }
}

if (errors.length > 0) {
  console.error(`README check failed (${file}):`);
  for (const e of errors) console.error(`  - ${e}`);
  console.error(`Required sections, in order: ${required.join(", ")}.`);
  process.exit(1);
}
console.log(`README check OK (${file})`);
