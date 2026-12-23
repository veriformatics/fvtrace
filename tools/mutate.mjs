// Mutation credit for Lean code (Lean ships no mutation tool): applies the default operators below
// to one source file, one site at a time, rebuilds, runs the tests, and lists every survivor.
// Usage: node tools/mutate.mjs <file.lean> [--lines A-B[,C-D…]] [--test "<cmd>"] [--timeout <s>] [--list]
// `--list` prints the mutant sites + their count and builds nothing (campaign sizing); Lean reads the
// file against its imports' .olean files, so those must be built.
// Outcome per mutant: killed (tests fail) · survived (tests pass) · incompetent (build fails).
// Default operators: == ↔ !=, < ↔ ≤ (<=), > ↔ ≥ (>=), && ↔ ||, true ↔ false, binary + ↔ -, removal
// of a prefix `!`, integer literal n → n + 1: tools/mutation-sites.lean finds them in Lean's own
// syntax tree.
import { execFileSync, spawn, spawnSync } from "node:child_process";
import { readFileSync, rmSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { parseArgs } from "node:util";

const usage =
  "usage: node tools/mutate.mjs <file.lean> [--lines A-B[,C-D…]] [--test CMD] [--build CMD] [--timeout S] [--list] [--help]\n";
const args = () => {
  try {
    return parseArgs({
      allowPositionals: true,
      options: {
        lines: { type: "string" },
        // The interpreter skips the native compile + link of the test binary (about 10× faster).
        test: { type: "string", default: "lake env lean --run TestPure.lean" },
        timeout: { type: "string", default: "120" },
        // The rebuild before each suite run; a stand-in lets the classifier be probed cheaply.
        build: { type: "string", default: "lake build Fvtrace Tests" },
        list: { type: "boolean", default: false },
        help: { type: "boolean", default: false },
      },
    });
  } catch {
    process.stderr.write(usage);
    return process.exit(2);
  }
};
const { values, positionals } = args();
if (values.help) {
  process.stdout.write(usage);
  process.exit(0);
}
const file = positionals[0];
if (!file || positionals.length !== 1) {
  process.stderr.write(usage);
  process.exit(2);
}
// `--lines A-B[,C-D…]`: the line ranges to mutate (default: the whole file).
const ranges = (values.lines ?? "1-999999").split(",").map((r) => {
  const [a = 1, b = a] = r.split("-").map(Number);
  return [a, b];
});
const inRanges = (/** @type {number} */ line) =>
  ranges.some(([a = 1, b = a]) => a <= line && line <= b);
const timeoutMs = Number(values.timeout) * 1000;
const original = readFileSync(file);
const backup = `${file}.mutate-backup`;
const restore = () => {
  writeFileSync(file, original);
  rmSync(backup, { force: true });
};
/** @type {import("node:child_process").ChildProcess | undefined} */
let current;
const killCurrent = () => {
  if (current?.pid !== undefined) {
    try {
      process.kill(-current.pid, "SIGKILL");
    } catch {
      // already exited
    }
  }
};

/** Every site in range, in order, as Lean's syntax tree gives it (tools/mutation-sites.lean).
 * @returns {{ pos: number, len: number, line: number, from: string, to: string }[]} */
const sites = () => {
  const lister = fileURLToPath(new URL("mutation-sites.lean", import.meta.url));
  const p = spawnSync("lake", ["env", "lean", "--run", lister, file], {
    encoding: "utf8",
    maxBuffer: 1 << 28,
    stdio: ["ignore", "pipe", "inherit"],
  });
  if (p.status !== 0) {
    process.stderr.write(`mutate: Lean cannot read ${file} (are its imports built?)\n`);
    process.exit(2);
  }
  return p.stdout
    .split("\n")
    .filter(Boolean)
    .map((row) => {
      const [pos = "", len = "", line = "", from = "", to = ""] = row.split("\t");
      return { pos: Number(pos), len: Number(len), line: Number(line), from, to };
    })
    .filter((s) => inRanges(s.line));
};

if (values.list) {
  const listed = sites();
  for (const s of listed) process.stdout.write(`${file}:${s.line} ${s.from} → ${s.to}\n`);
  process.stdout.write(`mutants: ${listed.length}\n`);
  process.exit(0);
}
// A campaign: a copy on disk + signal handlers restore the target even when it is interrupted.
// The loop awaits each child, so these handlers run mid-campaign.
for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"]) {
  process.on(signal, () => {
    killCurrent();
    restore();
    process.exit(130);
  });
}

/**
 * Runs `cmd` in its own process group; a timeout kills the whole group (bash → lake → lean).
 * @param {string} cmd
 * @returns {Promise<number>}
 */
const run = (cmd) =>
  new Promise((resolve) => {
    const child = spawn("bash", ["-c", cmd], { stdio: "ignore", detached: true });
    current = child;
    const timer = setTimeout(killCurrent, timeoutMs);
    child.on("exit", (code) => {
      clearTimeout(timer);
      current = undefined;
      resolve(code ?? 1);
    });
  });
// A failing unmutated suite would count every mutant as killed: check the baseline first.
if (
  (await run(`${values.build} >/dev/null 2>&1`)) !== 0 ||
  (await run(`${values.test} >/dev/null 2>&1`)) !== 0
) {
  process.stderr.write("mutate: the unmutated build or suite fails; fix it first\n");
  process.exit(2);
}

const mutants = sites();
const lines = original.toString("utf8").split("\n");
writeFileSync(backup, original);
/** @type {{ killed: number, survived: string[], incompetent: number }} */
const results = { killed: 0, survived: [], incompetent: 0 };
try {
  for (const [n, s] of mutants.entries()) {
    const [before, after] = [original.subarray(0, s.pos), original.subarray(s.pos + s.len)];
    writeFileSync(file, Buffer.concat([before, Buffer.from(s.to), after]));
    const label = `${file}:${s.line} ${s.from} → ${s.to}`;
    // Mutants share one build tree, so they run strictly in sequence.
    // oxlint-disable-next-line no-await-in-loop
    if ((await run(`${values.build} >/dev/null 2>&1`)) !== 0) {
      results.incompetent++;
      process.stdout.write(`[${n + 1}/${mutants.length}] incompetent ${label}\n`);
      // oxlint-disable-next-line no-await-in-loop
    } else if ((await run(`${values.test} >/dev/null 2>&1`)) !== 0) {
      results.killed++;
      process.stdout.write(`[${n + 1}/${mutants.length}] killed ${label}\n`);
    } else {
      results.survived.push(`${label}   | ${lines[s.line - 1]?.trim()}`);
      process.stdout.write(`[${n + 1}/${mutants.length}] SURVIVED ${label}\n`);
    }
  }
} finally {
  restore();
  execFileSync("bash", ["-c", `${values.build} >/dev/null 2>&1 || true`]);
}
process.stdout.write(
  `\nmutants: ${mutants.length} · killed ${results.killed} · survived ${results.survived.length}` +
    ` · incompetent ${results.incompetent}\n`,
);
for (const s of results.survived) process.stdout.write(`survivor ${s}\n`);
process.exit(results.survived.length === 0 ? 0 : 1);
