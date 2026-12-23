// The decoder against the format's published schema (`schema/trace.schema.json`, printed by
// `fvtrace schema`): both judge the same generated values of the fields that a pattern describes
// (kernel.md D-id, D-text, D-date, D-sha + the replay notice's reason), and `fvtrace check` refuses
// exactly the fields that the schema refuses. Tests/Decode.lean compares the decoder with those
// patterns written again in Lean, which a changed schema alone would leave green.
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { Ajv2020 } from "ajv/dist/2020.js";
import { bin, random, root } from "./cases.mjs";

const seed = Number(process.env["FVTRACE_ENGINE_SEED"] ?? "20261022");
const next = random(seed);

/** @param {number} bound a whole number below it */
const below = (bound) => Math.floor(next() * bound);
/** @template T @param {readonly T[]} xs @returns {T} */
function pick(xs) {
  const x = xs[below(xs.length)];
  if (x === undefined) throw new Error("nothing to pick from");
  return x;
}
/** `length` picks of `pool`'s characters. @param {string} pool @param {number} length */
const textFrom = (pool, length) => {
  const characters = Array.from(pool);
  return Array.from({ length }, () => pick(characters)).join("");
};

const two = (/** @type {number} */ bound) => String(below(bound)).padStart(2, "0");

// Each pool holds the ends of its pattern's character classes beside their nearest outsiders.
const values = {
  /** 1–64 ASCII letters, digits, _ . -, a letter first. */
  id: () =>
    textFrom("azAZ", below(12) === 0 ? 0 : 1) +
    textFrom(below(3) === 0 ? "azAZ09_.-@[`{/:, é" : "azAZ09_.-", pick([0, 1, 2, 5, 62, 63, 64])),
  /** A character other than a space or a line end; no control character but the line end. */
  text: () => textFrom("a \n\t\r\0\u000b\u001f\u007fé😀\u00a0", below(5)),
  date: () => {
    const date = `${textFrom("0129", 3)}${pick(["0", "9", "9", "x"])}-${two(15)}-${two(35)}`;
    return pick([date, date, date, date.slice(1), `${date}1`, date.replace("-", "/")]);
  },
  sha256: () =>
    textFrom("09af5c", pick([63, 64, 64, 64, 65])).replace(/^./, () => textFrom("0f0fagAF/:", 1)),
  reason: () =>
    pick([
      () => pick(["timeout", "cannot start", "output changed"]),
      () => pick(["Timeout", "exit", "exit ", "exit 0", "cannot  start", "output changed "]),
      () => `exit ${below(4294967296)}`,
      () => `exit 42949672${textFrom("0123456789", 2)}`,
      () => `exit ${textFrom("0123456789", 1 + below(11))}`,
    ])(),
};

void test(`the decoder refuses the fields that the published schema refuses (seed ${seed})`, () => {
  const facts = Array.from({ length: 3000 }, () => ({
    id: values.id(),
    subject: "S",
    kind: "result",
    text: values.text(),
    status: "open",
    route: "lean",
    evidence: {
      summary: "A proof.",
      artifacts: [{ path: "proof.lean", sha256: values.sha256() }],
      replay: {
        command: ["true"],
        output: "ab".repeat(32),
        failed: { date: values.date(), reason: values.reason() },
      },
    },
  }));
  const trace = {
    fvtrace: 1,
    analysis: { id: "A", title: "Generated", summary: "Generated values." },
    subjects: [{ id: "S", title: "Data", kind: "existing" }],
    questions: [{ id: "Q", title: "Question", text: "What holds?" }],
    facts,
    claims: [
      {
        id: "C",
        question: "Q",
        subject: "S",
        level: "descriptive",
        text: "It holds.",
        needs: ["F"],
      },
    ],
  };
  /** @type {unknown} */
  const schema = JSON.parse(readFileSync(new URL("schema/trace.schema.json", root), "utf8"));
  if (typeof schema !== "object" || schema === null) throw new Error("the schema is no object");
  const validate = new Ajv2020({ allErrors: true, strict: true }).compile(schema);
  validate(trace);
  const bySchema = new Set((validate.errors ?? []).map((e) => e.instancePath));

  const dir = mkdtempSync(join(tmpdir(), "fvtrace-decoder-"));
  try {
    writeFileSync(join(dir, "trace.json"), JSON.stringify(trace));
    const run = spawnSync(bin, ["check", "--json", "--trace", join(dir, "trace.json")], {
      cwd: dir,
      env: { ...process.env, FVTRACE_HOME: join(dir, "home") },
      encoding: "utf8",
      maxBuffer: 1 << 28,
    });
    assert.equal(run.status, 1, run.stderr);
    /** @type {unknown} */
    const report = JSON.parse(run.stdout);
    const errors =
      typeof report === "object" && report !== null && "errors" in report ? report.errors : null;
    assert.ok(Array.isArray(errors), "check --json printed no errors");
    const byDecoder = new Set(
      errors.map((/** @type {unknown} */ e) =>
        typeof e === "object" && e !== null && "path" in e ? String(e.path) : "",
      ),
    );
    assert.deepEqual(
      [...byDecoder].filter((path) => !bySchema.has(path)).slice(0, 5),
      [],
      "the decoder alone refuses",
    );
    assert.deepEqual(
      [...bySchema].filter((path) => !byDecoder.has(path)).slice(0, 5),
      [],
      "the schema alone refuses",
    );
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
  for (const field of ["id", "text", "artifacts/0/sha256", "failed/date", "failed/reason"]) {
    const refused = [...bySchema].filter((path) => path.endsWith(`/${field}`)).length;
    assert.ok(refused > 100 && refused < facts.length - 100, `${field}: ${refused} refused`);
  }
});
