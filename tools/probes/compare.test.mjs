// tools/compare.sh names every difference between two binaries: stand-ins that agree on all but one
// kind of run, stream or exit code; and it refuses an OLD that evaluates nothing.
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { chmodSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";

const envelope = JSON.stringify({
  schema: "fvtrace.evaluation/2",
  actions: [{ id: "a" }],
  experiments: [],
  claims: [{ id: "c" }],
  facts: [],
});

/** Compares a stand-in with itself but for `plant`: Bash that runs in NEW alone before the common
 * answer, its arguments in `$args`. @param {string} plant @param {string} [answer] */
function compared(plant, answer = envelope) {
  const dir = mkdtempSync(join(tmpdir(), "compare-probe-"));
  try {
    for (const [name, own] of [
      ["old", ""],
      ["new", plant],
    ]) {
      const bin = join(dir, name ?? "");
      writeFileSync(bin, `#!/usr/bin/env bash\nargs=" $* "\n${own}\nprintf '%s\\n' '${answer}'\n`);
      chmodSync(bin, 0o755);
    }
    return spawnSync(
      "bash",
      ["tools/compare.sh", "--timeout", "30", join(dir, "old"), join(dir, "new"), "wide"],
      { encoding: "utf8" },
    );
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

for (const [name, plant, difference] of /** @type {const} */ ([
  ["an exit code", "[[ $1 == check ]] && exit 3", "DIFF self check (rc)"],
  [
    "standard error after a usage line",
    "[[ $1 == check ]] && printf 'usage: fvtrace X\\nchanged\\n' >&2",
    "DIFF self check (err)",
  ],
  ["the replays listed", "[[ $1 == verify ]] && echo x", "DIFF self verify (out)"],
  [
    "the replays in JSON",
    '[[ $args == " verify --json "* ]] && echo x',
    "DIFF self verify --json (out)",
  ],
  [
    "the complete document",
    '[[ $args == *" --complete "* ]] && echo x',
    "DIFF self eval --complete (out)",
  ],
  [
    "a what-if's expansion",
    '[[ $args == *" --action "* && $args != *" --details "* ]] && echo x',
    "DIFF self eval --action a (out)",
  ],
  [
    "an item's details",
    '[[ $args == *" --details "* && $args != *" --action "* ]] && echo x',
    "DIFF self eval --details claim:c (out)",
  ],
  [
    "an item's details under an action",
    '[[ $args == *" --action "*" --details "* ]] && echo x',
    "DIFF self eval --action a --details claim:c (out)",
  ],
]))
  void test(`compare.sh names ${name}`, () => {
    const p = compared(plant);
    assert.equal(p.status, 1, p.stdout + p.stderr);
    assert.ok(p.stdout.split("\n").includes(difference), p.stdout.slice(0, 2000));
  });

for (const [name, answer] of /** @type {const} */ ([
  ["malformed JSON", "{"],
  ["two documents", `${envelope}${envelope}`],
  ["another envelope form", '{"schema":"fvtrace.evaluation/1"}'],
]))
  void test(`compare.sh refuses an OLD that prints ${name}`, () => {
    const p = compared("", answer);
    assert.equal(p.status, 2, p.stdout);
    assert.match(p.stderr, /prints no single fvtrace\.evaluation\/2 document/);
  });
