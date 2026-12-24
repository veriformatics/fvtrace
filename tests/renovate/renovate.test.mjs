// Renovate's regex managers compile each matchString with the `g` flag alone (no `m`): `^` anchors
// at the file start only. Each custom manager must extract the dependencies of the file it names.
// The hosted app compiles every regex with RE2, the tests here with JS RegExp: `beyondRe2` reads each
// by the grammar that both share (github.com/google/re2/wiki/Syntax) + refuses the rest by name.
// The full compile = `tools/renovate.sh check` (RE2 itself), run on each renovate.json edit.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const root = new URL("../../", import.meta.url);
const config = process.env["FVTRACE_RENOVATE_JSON"] ?? new URL("renovate.json", root);
/** @type {unknown} */
const raw = JSON.parse(readFileSync(config, "utf8"));

/** @param {unknown} v @returns {string[]} */
function strings(v) {
  return Array.isArray(v) ? v.filter((x) => typeof x === "string") : [];
}

const managers = (
  typeof raw === "object" &&
  raw !== null &&
  "customManagers" in raw &&
  Array.isArray(raw.customManagers)
    ? raw.customManagers
    : []
).map((/** @type {unknown} */ m) =>
  typeof m === "object" && m !== null
    ? {
        managerFilePatterns: strings("managerFilePatterns" in m ? m.managerFilePatterns : []),
        matchStrings: strings("matchStrings" in m ? m.matchStrings : []),
      }
    : { managerFilePatterns: [], matchStrings: [] },
);

/** What each file pins, read by its own column format: [depName, currentValue, packageName] as the
 * manager's named groups must give them ("" = a group its regex does not have).
 * @type {Record<string, (lines: string[]) => string[][]>} */
const pins = {
  "lean-toolchain": ([line = ""]) => [["", line.slice(line.indexOf(":v") + 2), ""]],
  "tools/tools.lock": (lines) =>
    lines
      .map((l) => l.split(" "))
      .filter(([, , platform]) => platform === "linux-x86_64")
      .map(([name = "", version = "", , , url = ""]) => [
        name,
        version,
        new URL(url).pathname.split("/").slice(1, 3).join("/"),
      ]),
  "tools/wasm.lock": (lines) =>
    lines
      .map((l) => l.split(" "))
      .filter(
        ([name, , platform]) =>
          name === "lean-runtime" || (name === "emsdk" && platform === "linux-x86_64"),
      )
      .map(([name = "", version = ""]) => [name, version, ""]),
};

const words = (/** @type {string[][]} */ rows) => rows.map((r) => r.join(" ")).toSorted();

void test("the regex custom managers extract every pin of each file, whole", () => {
  for (const [file, read] of Object.entries(pins)) {
    const mine = managers.filter((m) =>
      m.managerFilePatterns.some((p) => new RegExp(p.slice(1, -1)).test(file)),
    );
    const text = readFileSync(new URL(file, root), "utf8");
    const found = mine.flatMap((manager) =>
      manager.matchStrings.flatMap((s) =>
        [...text.matchAll(new RegExp(s, "g"))].map((m) =>
          ["depName", "currentValue", "packageName"].map((g) => m.groups?.[g] ?? ""),
        ),
      ),
    );
    const wanted = read(text.split("\n").filter((l) => l && !l.startsWith("#")));
    assert.ok(wanted.length > 0, `${file} pins nothing`);
    assert.deepEqual(words(found), words(wanted), file);
  }
});

/** @param {unknown} v @param {string} key @returns {[string, string][]} every string + its key */
function entries(v, key = "") {
  if (typeof v === "string") return [[key, v]];
  if (Array.isArray(v)) return v.flatMap((x) => entries(x, key));
  if (typeof v === "object" && v !== null)
    return Object.entries(v).flatMap(([k, x]) => entries(x, k));
  return [];
}

/** Renovate's regex strings: `matchStrings`, `extractVersionTemplate` + every `/…/flags` pattern. */
const regexes = entries(raw).flatMap(([key, s]) => {
  const slashed = /^\/(.+)\/[a-z]*$/s.exec(s);
  if (slashed?.[1] !== undefined) return [slashed[1]];
  return key === "matchStrings" || key === "extractVersionTemplate" ? [s] : [];
});

/** The first construct outside the grammar that JS and RE2 read alike, or undefined: literals, `.`,
 * `^`, `$`, classes, groups, alternation, greedy + lazy quantifiers up to 1000 (nested counts
 * multiplied, a count of 0 as 1: RE2's repetition limit).
 * @param {string} re @returns {string | undefined} */
function beyondRe2(re) {
  let i = 0;
  /** @type {string | undefined} */
  let bad;
  const refuse = (/** @type {number} */ from, /** @type {number} */ to) => {
    bad ??= re.slice(from, to);
    i = re.length;
  };
  /** Reads an escape at i. @param {boolean} inClass */
  const escape = (inClass) => {
    const m = /^\\(?:x[0-9A-Fa-f]{2}|[dDsSwWfnrtv]|[^0-9A-Za-z\u0080-\uffff])/.exec(re.slice(i));
    if (m) i += m[0].length;
    else if (!inClass && /^\\[bB]/.test(re.slice(i))) i += 2;
    else refuse(i, i + 2);
  };
  const charClass = () => {
    const from = i;
    i += re[i + 1] === "^" ? 2 : 1;
    // JS reads `[]` as an empty class, RE2 as one that holds `]`; `[:` opens a class name in RE2.
    if (re[i] === "]") return refuse(from, i + 1);
    while (i < re.length && re[i] !== "]") {
      if (re.startsWith("[:", i)) refuse(i, i + 2);
      else if (re[i] === "\\") escape(true);
      else i++;
    }
    i++;
  };
  /** @returns {number} the largest product of nested counts */
  const alternatives = () => {
    let largest = 1;
    while (i < re.length && re[i] !== ")") {
      const from = i;
      let inner = 1;
      const c = re[i] ?? "";
      if (c === "\\") escape(false);
      else if (c === "[") charClass();
      else if (c === "(") {
        const head = /^\((?:\?(?::|<[A-Za-z_]\w*>|[ims]+:))?(?!\?)/.exec(re.slice(i));
        if (!head) refuse(i, i + 4);
        else {
          i += head[0].length;
          inner = alternatives();
          i++;
        }
      } else if (/[*+?]/.test(c)) refuse(i, i + 1);
      else i++;
      const q = /^(?:[*+?]|\{(\d+)(?:,(\d*))?\})\??/.exec(re.slice(i));
      if (q) {
        const count = Math.max(1, Number(q[1] ?? 1), Number(q[2] || 1));
        inner *= count;
        i += q[0].length;
        if (inner > 1000) refuse(from, i);
        else if (/^(?:[*+?]|\{\d+(?:,\d*)?\})/.test(re.slice(i))) refuse(i - q[0].length, i + 1);
      }
      largest = Math.max(largest, inner);
    }
    return largest;
  };
  alternatives();
  return bad;
}

void test("every regex compiles under RE2's syntax", () => {
  assert.ok(regexes.length >= 6, `found ${regexes.length} regexes in renovate.json`);
  for (const re of regexes) {
    const bad = beyondRe2(re);
    assert.equal(bad, undefined, `RE2 refuses ${JSON.stringify(bad)} in ${JSON.stringify(re)}`);
    assert.doesNotThrow(() => new RegExp(re), re);
  }
});

void test("beyondRe2 names lookaround, backreferences, possessives, escapes, classes + repetitions RE2 lacks", () => {
  // Each refused by RE2 itself (google-re2 1.1), or read as another set (`[]`, `[^]`).
  for (const re of [
    "(?<!x)y",
    "(?=x)",
    "(?!x)",
    "(?<=x)",
    "(?>x)",
    "(x)\\1",
    "(?<n>x)\\k<n>",
    "x*+",
    "x**",
    "\\x",
    "\\cK",
    "\\u0041",
    "[\\b]",
    "[]x]",
    "[^](?=x)",
    "x{1001}",
    "x{2,1001}",
    "x{1001,}",
    "(a{100}){11}",
    "(a{1000}){2}",
    "(a{1001}){0}",
  ])
    assert.notEqual(beyondRe2(re), undefined, re);
  for (const re of [
    "(?<v>\\S+)",
    "(?:^|\\n)x",
    "[^/]+\\.",
    "\\bx\\b",
    "\\v\\x41",
    "(?i:x)",
    "a+?b{2}",
    "x{1000}",
    "(a{100}){10}",
    "a{b}",
    "x|(y|z)*",
  ])
    assert.equal(beyondRe2(re), undefined, re);
});

/** Every value of `key`, whatever its type: one that Renovate reads as unset is a value too.
 * @param {unknown} v @param {string} key @returns {unknown[]} */
function settings(v, key) {
  if (typeof v !== "object" || v === null) return [];
  /** @type {[string, unknown][]} */
  const pairs = Object.entries(v);
  return pairs.flatMap(([k, x]) => (k === key ? [x] : settings(x, key)));
}

void test("minimumReleaseAge holds the 7-day floor everywhere it is set (deps.md)", () => {
  const top = typeof raw === "object" && raw !== null && "minimumReleaseAge" in raw;
  assert.ok(top, "renovate.json sets no minimumReleaseAge");
  for (const age of settings(raw, "minimumReleaseAge")) {
    const m = typeof age === "string" ? /^(\d+) (day|week)s?$/.exec(age) : null;
    const days = m ? Number(m[1]) * (m[2] === "week" ? 7 : 1) : 0;
    assert.ok(days >= 7, `minimumReleaseAge ${JSON.stringify(age)} is under 7 days`);
  }
});

// Node's release index (Renovate's `node-version` source) gives a day without a time, which the bot
// reads as midnight: an age of 7 days ends up to a day before the floor does.
void test("Node waits 8 days: its releases carry a day without a time (deps.md)", () => {
  const node = settings(raw, "packageRules")
    .flat()
    .filter((rule) => settings(rule, "matchManagers").flat().includes("nodenv"));
  assert.deepEqual(
    node.flatMap((rule) => settings(rule, "minimumReleaseAge")),
    ["8 days"],
  );
});
