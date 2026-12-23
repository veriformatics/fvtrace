import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { exportedPage } from "../../tests/engine/cases.mjs";

/** The timer's rows for the synthetic study's page, its engine's answer number 2 (the details)
 * changed by `plant` (JavaScript over `text`). @param {string} plant */
function rows(plant) {
  const dir = mkdtempSync(join(tmpdir(), "scale-page-"));
  try {
    const page = join(dir, "page.html");
    const preload = join(dir, "plant.mjs");
    writeFileSync(page, exportedPage());
    // The loader decodes each answer with one fatal decoder; load's answer is the first.
    writeFileSync(
      preload,
      `const decode = TextDecoder.prototype.decode;
let answers = 0;
TextDecoder.prototype.decode = function (...args) {
  const text = decode.apply(this, args);
  return this.fatal && ++answers === 3 ? (${plant}) : text;
};`,
    );
    const p = spawnSync(
      process.execPath,
      ["--import", preload, "tools/scale-page.mjs", page, "O2=checked", "success:E1", "claim:C1"],
      { encoding: "utf8" },
    );
    assert.equal(p.status, 0, p.stderr);
    return p.stdout
      .trim()
      .split("\n")
      .map((l) => l.split(" ").slice(0, 2).join(" "));
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

const expected = (/** @type {number} */ rc) => [
  "page 0",
  "page:whatif 0",
  `page:details:claim ${rc}`,
  "page:action 0",
];

void test("the page timer counts a whole answer of the asked kind", () => {
  assert.deepEqual(rows("text"), expected(0));
});
for (const [name, plant] of /** @type {const} */ ([
  ["an empty answer", '""'],
  ["text that is no document", '"not JSON"'],
  ["a cut document", "text.slice(0, -2)"],
  ["another kind of document", 'text.replace("details/1", "evaluation/2")'],
  ["a problem", "'{\\n  \"problem\": {}\\n}\\n'"],
]))
  void test(`the page timer fails ${name}`, () => {
    assert.deepEqual(rows(plant), expected(1));
  });
