// The GUI opens on a trace's first question, so a claim belongs to it: a page that shows a board
// (every shape's but `invalid`) then holds a card for tools/scale-gui.mjs to click (probe scale).
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";

const scale = (/** @type {string[]} */ ...args) =>
  execFileSync("node", ["tools/scale.mjs", ...args], { encoding: "utf8" });

/** The first question's id + how many claims it holds. */
const FIRST_QUESTION =
  ".questions[0].id as $q | $q, ([.claims[] | select(.question == $q)] | length)";

void test("each shape's first question holds a claim", () => {
  const dir = mkdtempSync(join(tmpdir(), "scale-shapes-"));
  try {
    const shapes = scale("shapes").trim().split("\n");
    assert.ok(shapes.includes("wide") && shapes.includes("questions"), shapes.join(" "));
    for (const shape of shapes) {
      scale(shape, "3", join(dir, shape));
      const [first, held] = execFileSync(
        "jq",
        ["-r", FIRST_QUESTION, join(dir, shape, "trace.json")],
        { encoding: "utf8" },
      )
        .trim()
        .split("\n");
      assert.ok(Number(held) > 0, `${shape}: the first question ${first} holds no claim`);
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
