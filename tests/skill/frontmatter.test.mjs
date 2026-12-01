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

/** A value's string, or the reason a YAML parser could read it otherwise. @param {string} v
 * @returns {{ value: string } | { error: string }} */
export function scalar(v) {
  if (v === "") return { error: "an empty value" };
  if (v.startsWith('"')) {
    if (v.length < 2 || !v.endsWith('"')) return { error: "a double-quoted value left open" };
    try {
      return { value: JSON.parse(v) };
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
  // YAML 1.2's core schema (+ 1.1's booleans, which PyYAML still reads) types these as non-strings.
  const nonString =
    /^(true|false|yes|no|on|off|y|n|null|~|[-+]?[0-9]+|0o[0-7]+|0x[0-9a-f]+|[-+]?(\.[0-9]+|[0-9]+(\.[0-9]*)?)(e[-+]?[0-9]+)?|[-+]?\.inf|\.nan)$/i;
  if (nonString.test(v)) return { error: "a plain value YAML reads as a non-string; quote it" };
  return { value: v };
}

/** The frontmatter's fields + every error as `SKILL.md:<line>: <field>: <reason>`.
 * @param {string} text @returns {{ fields: Fields, errors: string[] }} */
export function frontmatter(text) {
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
    const top = /^([a-z][a-z0-9-]*):(?: (.*))?$/.exec(line);
    const nested = /^ {2}([a-z][a-z0-9-]*): (.*)$/.exec(line);
    const [into, m] = top ? [fields, top] : nested && map ? [map, nested] : [undefined, undefined];
    if (!into || !m) {
      errors.push(`${at}: not a "key: value" line`);
      continue;
    }
    const key = m[1] ?? "";
    const path = top ? key : `${mapKey}.${key}`;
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

test("SKILL.md's frontmatter parses as YAML and carries the Agent Skills fields", () => {
  const { fields, errors } = frontmatter(skill);
  const known = ["name", "description", "license", "compatibility", "metadata", "allowed-tools"];
  for (const key of Object.keys(fields))
    if (!known.includes(key)) errors.push(`SKILL.md: ${key}: not an Agent Skills field`);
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
  const release = typeof meta === "object" ? meta["fvtrace"] : undefined;
  if (release !== version)
    errors.push(
      `SKILL.md: metadata.fvtrace "${String(release)}" != Fvtrace/Version.lean "${String(version)}"`,
    );
  assert.deepEqual(errors, []);
});

test("the subset refuses what YAML reads otherwise and keeps what it reads as text", () => {
  const one = (/** @type {string} */ v) => scalar(v);
  assert.deepEqual(one("a: b"), {
    error: 'a plain value holds ": " (YAML reads a mapping); quote it',
  });
  assert.ok("error" in one("a #b"));
  assert.ok("error" in one("- a"));
  assert.ok("error" in one("a:"));
  assert.deepEqual(one("0.1.0"), { value: "0.1.0" });
  assert.ok("error" in one("yes"));
  assert.ok("error" in one("0x1F"));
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
  assert.deepEqual(frontmatter("---\n  v: 1\n---\n").errors, [
    'SKILL.md:2: not a "key: value" line',
  ]);
  assert.deepEqual(frontmatter("---\na: 1\na: 2\n---\n").errors.length, 3);
});
