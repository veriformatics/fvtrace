// package.json `engines.node` = the Node versions on which every locked dev package runs: Renovate
// leaves the field alone (renovate.json) while the packages' own ranges move in pnpm-lock.yaml.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { at, load, loadAll, map, text } from "../../tools/yaml.mjs";

/** `^a.b.c` | `>=a.b.c` alternatives, the two forms in use. @param {string} range */
const parse = (range) =>
  range.split("||").map((part) => {
    const m = /^\s*(\^|>=)\s*(\d+)(?:\.(\d+))?(?:\.(\d+))?\s*$/.exec(part);
    assert.ok(m, `unread range "${part}" in "${range}"`);
    return { open: m[1] === ">=", floor: [m[2], m[3], m[4]].map((n) => Number(n ?? 0)) };
  });
const from = (/** @type {number[]} */ v, /** @type {number[]} */ floor) => {
  const i = floor.findIndex((n, k) => n !== v[k]);
  return i < 0 || (v[i] ?? 0) > (floor[i] ?? 0);
};
/** `range` holds `version` + (`open`) every later one.
 * @param {string} range @param {number[]} version @param {boolean} [open] */
const holds = (range, version, open = false) =>
  parse(range).some(
    (r) => from(version, r.floor) && (r.open || (!open && version[0] === r.floor[0])),
  );

const engines = text(at(load("package.json"), "engines", "node"));

void test("every locked package runs on each Node version that package.json admits", () => {
  // pnpm 12 writes two documents: its own configuration packages, then the project's.
  const locked = loadAll("pnpm-lock.yaml")
    .flatMap((doc) => Object.entries(map(at(doc, "packages"))))
    .map(([name, entry]) => ({ name, range: at(entry, "engines", "node") }))
    .filter(({ range }) => range !== undefined);
  assert.ok(locked.length > 0, "pnpm-lock.yaml names no engine");
  for (const own of parse(engines))
    for (const { name, range } of locked)
      assert.ok(
        holds(text(range), own.floor, own.open),
        `engines.node "${engines}" admits versions that ${name} ("${text(range)}") refuses`,
      );
});

void test("package.json admits the Node that .node-version pins", () => {
  const pin = readFileSync(".node-version", "utf8").trim();
  assert.ok(holds(engines, pin.split(".").map(Number)), `${pin} is outside "${engines}"`);
});
