// skill/fvtrace/SKILL.md's frontmatter as agent hosts read it (YAML), through a strict subset that
// refuses every line a YAML parser could read otherwise: a plain (unquoted) value holding ": " (a
// nested mapping) or " #" (a comment), opening with an indicator, closing with ":", or reading as a
// non-string. Fields per the Agent Skills spec (name = the folder, ≤ 64; description ≤ 1024;
// compatibility ≤ 500) + license + metadata.fvtrace = the release (Fvtrace/Version.lean).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const skillUrl = new URL("../../skill/fvtrace/SKILL.md", import.meta.url);
const skill = readFileSync(process.env["FVTRACE_SKILL_MD"] ?? skillUrl, "utf8");
const version = /def version : String := "([^"]*)"/.exec(
  readFileSync(new URL("../../Fvtrace/Version.lean", import.meta.url), "utf8"),
)?.[1];

/** @typedef {{ [key: string]: string | Fields }} Fields */

/** The implicit types of YAML 1.2's core schema + PyYAML's YAML 1.1 resolvers (`resolver.py`):
 * booleans, null, merge + value keys, ints (binary, octal, hex, sexagesimal, `_` separators),
 * floats, timestamps — each a reading other than a string. */
const nonString = [
  /^(?:true|false|yes|no|on|off|y|n|null|~|=|<<)$/i,
  /^[-+]?(?:[0-9]+|0b[01_]+|0o?[0-7_]+|0x[0-9a-f_]+|(?:0|[1-9][0-9_]*)(?::[0-5]?[0-9])*)$/i,
  /^[-+]?(?:[0-9][0-9_]*\.[0-9_]*(?:e[-+]?[0-9]+)?|\.[0-9][0-9_]*(?:e[-+]?[0-9]+)?|[0-9][0-9_]*(?::[0-5]?[0-9])+\.[0-9_]*|[0-9]+e[-+]?[0-9]+)$/i,
  /^(?:[-+]?\.inf|\.nan)$/i,
  /^[0-9]{4}-[0-9]{1,2}-[0-9]{1,2}(?:(?:[Tt]|[ \t]+)[0-9]{1,2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]*)?(?:[ \t]*(?:Z|[-+][0-9]{1,2}(?::[0-9]{2})?))?)?$/,
];

/** A character YAML refuses (outside `c-printable`) or reads as a line end in one version alone. */
const unprintable =
  /[^\t\n\r\x20-\x7E\xA0-\uD7FF\uE000-\uFFFD\u{10000}-\u{10FFFF}]|[\u2028\u2029\uFEFF]/u;

/** A value's string, or the reason a YAML parser could read it otherwise. @param {string} v
 * @returns {{ value: string } | { error: string }} */
function scalar(v) {
  if (v === "") return { error: "an empty value" };
  if (v.startsWith('"')) {
    if (v.length < 2 || !v.endsWith('"')) return { error: "a double-quoted value left open" };
    try {
      return { value: String(JSON.parse(v)) };
    } catch {
      return { error: "a double-quoted value with an escape outside JSON's" };
    }
  }
  if (v.startsWith("'")) {
    const inner = v.slice(1, -1);
    if (v.length < 2 || !v.endsWith("'") || /(^|[^'])'('')*([^']|$)/.test(inner))
      return { error: "a single-quoted value left open" };
    return { value: inner.replaceAll("''", "'") };
  }
  if (v.includes(": "))
    return { error: 'a plain value holds ": " (YAML reads a mapping); quote it' };
  if (v.includes(" #"))
    return { error: 'a plain value holds " #" (YAML reads a comment); quote it' };
  if (/^[-?:,[\]{}#&*!|>%@`]/.test(v))
    return { error: "a plain value opens with an indicator; quote it" };
  if (v.endsWith(":")) return { error: 'a plain value closes with ":"; quote it' };
  if (v !== v.trimEnd()) return { error: "a plain value with trailing white space" };
  if (nonString.some((r) => r.test(v)))
    return { error: "a plain value YAML reads as a non-string; quote it" };
  return { value: v };
}

/** The frontmatter's fields + every error as `SKILL.md:<line>: <field>: <reason>`.
 * @param {string} text @returns {{ fields: Fields, errors: string[] }} */
function frontmatter(text) {
  /** @type {Fields} */
  const fields = {};
  /** @type {string[]} */
  const errors = [];
  const lines = text.split("\n");
  const end = lines.indexOf("---", 1);
  if (lines[0] !== "---" || end < 0) return { fields, errors: ["SKILL.md:1: no --- frontmatter"] };
  /** @type {Fields | undefined} */
  let map;
  let mapKey = "";
  const seen = new Set();
  for (let i = 1; i < end; i++) {
    const line = lines[i] ?? "";
    const at = `SKILL.md:${i + 1}`;
    if (line.includes("\t")) {
      errors.push(`${at}: a tab (YAML indents with spaces)`);
      continue;
    }
    if (unprintable.test(line)) {
      errors.push(`${at}: a character YAML does not print`);
      continue;
    }
    // YAML strips every separator space after the colon before it types the value.
    const top = /^([a-z][a-z0-9-]*):(?: +(.*))?$/.exec(line);
    const nested = /^ {2}([a-z][a-z0-9-]*): +(.*)$/.exec(line);
    const [into, m] = top ? [fields, top] : nested && map ? [map, nested] : [undefined, undefined];
    if (!into || !m) {
      errors.push(`${at}: not a "key: value" line`);
      continue;
    }
    const key = m[1] ?? "";
    const path = top ? key : `${mapKey}.${key}`;
    if (nonString.some((r) => r.test(key)))
      errors.push(`${at}: ${path}: a key YAML reads as a non-string`);
    if (seen.has(path)) errors.push(`${at}: ${path}: named twice`);
    seen.add(path);
    if (top && m[2] === undefined) {
      map = into[key] = {};
      mapKey = key;
      continue;
    }
    if (top) map = undefined;
    const s = scalar(m[2] ?? "");
    if ("error" in s) errors.push(`${at}: ${key}: ${s.error}`);
    else into[key] = s.value;
  }
  return { fields, errors };
}

void test("SKILL.md's frontmatter parses as YAML and carries the Agent Skills fields", () => {
  const { fields, errors } = frontmatter(skill);
  const known = new Set([
    "name",
    "description",
    "license",
    "compatibility",
    "metadata",
    "allowed-tools",
  ]);
  for (const [key, v] of Object.entries(fields)) {
    if (!known.has(key)) errors.push(`SKILL.md: ${key}: not an Agent Skills field`);
    else if (key !== "metadata" && typeof v !== "string")
      errors.push(`SKILL.md: ${key}: a mapping; the Agent Skills spec reads a string`);
  }
  /** @param {string} key @param {number} max */
  const text = (key, max) => {
    const v = fields[key];
    if (typeof v !== "string" || v.length === 0) errors.push(`SKILL.md: ${key}: missing`);
    else if (v.length > max) errors.push(`SKILL.md: ${key}: ${v.length} characters > ${max}`);
  };
  text("name", 64);
  text("description", 1024);
  text("license", Infinity);
  text("compatibility", 500);
  if (fields["name"] !== "fvtrace") errors.push('SKILL.md: name: not the folder name "fvtrace"');
  const meta = fields["metadata"];
  const named = typeof meta === "object" ? meta["fvtrace"] : undefined;
  const release = typeof named === "string" ? named : "none";
  if (release !== version)
    errors.push(
      `SKILL.md: metadata.fvtrace "${release}" != Fvtrace/Version.lean "${String(version)}"`,
    );
  assert.deepEqual(errors, []);
});

void test("the subset refuses what YAML reads otherwise and keeps what it reads as text", () => {
  const one = scalar;
  assert.deepEqual(one("a: b"), {
    error: 'a plain value holds ": " (YAML reads a mapping); quote it',
  });
  assert.ok("error" in one("a #b"));
  assert.ok("error" in one("- a"));
  assert.ok("error" in one("a:"));
  assert.deepEqual(one("0.1.0"), { value: "0.1.0" });
  assert.ok("error" in one("yes"));
  assert.ok("error" in one("0x1F"));
  // PyYAML (YAML 1.1) reads each of these as a date, datetime or int.
  for (const v of ["2026-12-01", "2026-12-01 10:00:00", "1:30", "0b101", "1_000", "089", "1e5"])
    assert.ok("error" in one(v), v);
  for (const v of ["1.2.3", "v0.1", "Apache-2.0 WITH LLVM-exception"])
    assert.deepEqual(one(v), { value: v });
  assert.ok("error" in one("1.5"));
  assert.ok("error" in one("true"));
  assert.ok("error" in one('"open'));
  assert.ok("error" in one("'it's'"));
  assert.deepEqual(one('"a: b"'), { value: "a: b" });
  assert.deepEqual(one("'it''s'"), { value: "it's" });
  assert.deepEqual(one("a:b, c#d"), { value: "a:b, c#d" });
  const { fields, errors } = frontmatter('---\nname: x\nmetadata:\n  v: "1"\n---\n');
  assert.deepEqual(errors, []);
  assert.deepEqual(fields, { name: "x", metadata: { v: "1" } });
  // Extra separator spaces: YAML types the value without them.
  assert.deepEqual(frontmatter("---\nd:  2001-12-15\n---\n").errors, [
    "SKILL.md:2: d: a plain value YAML reads as a non-string; quote it",
  ]);
  assert.deepEqual(frontmatter("---\n  v: 1\n---\n").errors, [
    'SKILL.md:2: not a "key: value" line',
  ]);
  assert.deepEqual(frontmatter("---\na: 1\na: 2\n---\n").errors.length, 3);
  // YAML 1.1 reads `on` + `yes` as one key, true.
  assert.deepEqual(frontmatter("---\nmetadata:\n  on: a\n  yes: b\n---\n").errors, [
    "SKILL.md:3: metadata.on: a key YAML reads as a non-string",
    "SKILL.md:4: metadata.yes: a key YAML reads as a non-string",
  ]);
  for (const c of ["\u0001", "\u0085", "\u2028", "\uFEFF"])
    assert.deepEqual(frontmatter(`---\nd: a${c}b\n---\n`).errors, [
      "SKILL.md:2: a character YAML does not print",
    ]);
});
