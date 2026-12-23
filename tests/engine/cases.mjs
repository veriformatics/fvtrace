// The page engine's differential cases (`.agent/contracts/kernel.md` E-wasm): snapshots + what-if
// specs + request sequences that the WebAssembly build (through `web/engine.js`) and the native
// engine (`fvtrace-tests --answer-snapshot`) both answer; every answer must match byte for byte.
// Built from trace JSON (a snapshot is the trace's text + bindings + review), so both sides read
// exactly the same input.
import { execFileSync } from "node:child_process";
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

export const root = new URL("../../", import.meta.url);
export const testsBin = fileURLToPath(new URL(".lake/build/bin/fvtrace-tests", root));
export const bin = fileURLToPath(new URL(".lake/build/bin/fvtrace", root));

/** `fvtrace export --html` of the synthetic study, pinned in a temporary project + data folder:
 * the page a user gets. @returns {string} the page's HTML */
export function exportedPage() {
  const dir = mkdtempSync(join(tmpdir(), "fvtrace-engine-page-"));
  try {
    const project = join(dir, "proj");
    cpSync(new URL("examples/synthetic/project", root), project, { recursive: true });
    const env = { ...process.env, FVTRACE_HOME: join(dir, "home") };
    const run = (/** @type {string[]} */ args) =>
      execFileSync(bin, args, { cwd: project, env, encoding: "utf8" }).trim();
    run(["init"]);
    writeFileSync(run(["path"]), readFileSync(new URL("examples/synthetic/trace.json", root)));
    run(["pin"]);
    run(["export", "--html", join(dir, "claims.html")]);
    return readFileSync(join(dir, "claims.html"), "utf8");
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

/** @typedef {Record<string, unknown>} Json */
/** `large`: each answer evaluates a large trace in both engines, so its requests are a sample.
 * @typedef {{ name: string, snapshot: string, specs: string[], large?: boolean }} Case */

const statuses = ["proved", "checked", "assumed", "tested", "open", "violated"];

/** mulberry32: the same seed gives the same cases. @param {number} seed */
export function random(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** @param {unknown} v @returns {v is Json} */
const isJson = (v) => typeof v === "object" && v !== null && !Array.isArray(v);

/** A fresh parse of a trace file (cases edit it freely). @param {string} path @returns {Json} */
function traceAt(path) {
  /** @type {unknown} */
  const v = JSON.parse(readFileSync(new URL(path, root), "utf8"));
  if (!isJson(v)) throw new Error(`${path}: no object`);
  return v;
}

/** @param {unknown} v @returns {Json[]} */
const records = (v) => (Array.isArray(v) ? v.filter(isJson) : []);

/** @param {Json} trace @returns {string[]} */
const factIds = (trace) =>
  records(trace["facts"]).flatMap((f) => (typeof f["id"] === "string" ? [f["id"]] : []));

/**
 * A snapshot of `trace`: a binding per verified fact + exclusion (`stale` ids read changed).
 * @param {Json} trace @param {{ stale?: string[], review?: string }} [opts]
 */
function snapshotOf(trace, { stale = [], review = "draft" } = {}) {
  const verified = [...records(trace["facts"]), ...records(trace["exclusions"])].filter(
    (x) => x["status"] === "proved" || x["status"] === "checked",
  );
  const bindings = verified.map((x) =>
    stale.includes(String(x["id"]))
      ? { id: x["id"], current: false, reasons: ["changed proofs/Contrast.lean"] }
      : { id: x["id"], current: true, reasons: [] },
  );
  return JSON.stringify({
    schema: "fvtrace.snapshot/1",
    trace: JSON.stringify(trace),
    bindings,
    digest: "ab".repeat(32),
    review,
  });
}

/** @param {string} html */
export function snapshotOfPage(html) {
  return html.split('id="fvtrace-snapshot">')[1]?.split("</script>")[0] ?? "";
}

/** The exported page's own snapshot as a case. @param {string} html @returns {Case} */
export const pageCase = (html) => ({
  name: "the exported page's own snapshot",
  snapshot: snapshotOfPage(html),
  specs: [
    "",
    "O2=checked,EN2=proved",
    "O3=checked,O2=checked,EN2=proved",
    "R1=violated",
    "ZZ=proved",
  ],
});

/** An export of the engine's instance as a function on numbers (a pointer or a length).
 * @param {WebAssembly.Exports} exports @param {string} name
 * @returns {(...args: number[]) => number} */
export function call(exports, name) {
  const f = exports[name];
  if (typeof f !== "function") throw new Error(`no ${name}`);
  return (...args) => {
    /** @type {unknown} */
    const r = Reflect.apply(f, undefined, args);
    return typeof r === "number" ? r : 0;
  };
}

/** The page's engine block (base64 gzip). @param {string} html */
export const engineOfPage = (html) =>
  html.split('id="fvtrace-engine">')[1]?.split("</script>")[0] ?? "";

/** The native engine's answers for the what-ifs `specs` on `snapshot`, in order (requests
 * `{whatif}`). @param {string} snapshot @param {string[]} specs @returns {string[]} */
const nativeAnswers = (snapshot, specs) =>
  nativeRequests(
    snapshot,
    specs.map((whatif) => JSON.stringify({ whatif })),
  );

/** The native engine's answers to `requests` (`kernel.md` E-request), in order through one engine;
 * a refused snapshot answers its problem alone.
 * @param {string} snapshot @param {string[]} requests @returns {string[]} */
export function nativeRequests(snapshot, requests) {
  const dir = mkdtempSync(join(tmpdir(), "fvtrace-engine-"));
  try {
    writeFileSync(join(dir, "snapshot.json"), snapshot);
    writeFileSync(join(dir, "requests.json"), JSON.stringify(requests));
    const out = execFileSync(
      testsBin,
      ["--answer-snapshot", join(dir, "snapshot.json"), join(dir, "requests.json")],
      { encoding: "utf8", maxBuffer: 1 << 30 },
    );
    /** @type {unknown} */
    const answers = JSON.parse(out);
    if (!Array.isArray(answers) || !answers.every((a) => typeof a === "string"))
      throw new Error("fvtrace-tests --answer-snapshot printed no list of strings");
    return answers;
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

/** @param {Record<string, string>} r */
const req = (r) => JSON.stringify(r);

/** An answer that is a problem (`kernel.md` E-request). @param {string | undefined} text */
const isProblem = (text) => {
  /** @type {unknown} */
  const v = JSON.parse(text ?? "null");
  return !isJson(v) || "problem" in v;
};

/** The ids that an envelope lists under `key`. @param {string} envelope @param {string} key */
export function listedIds(envelope, key) {
  /** @type {unknown} */
  const env = JSON.parse(envelope);
  return isJson(env) ? records(env[key]).map((r) => String(r["id"])) : [];
}

/** One case's request sequence (`kernel.md` E-wasm): its what-ifs, then every one-click action, the
 * details of the items (experiments + claims at the recorded view, facts at a what-if the engine
 * accepts), refusals of each kind, and state carried across (back to recorded, repeats); a large
 * case samples three actions + three items of each kind.
 * @param {Case} c @returns {string[]} */
export function requestsFor(c) {
  const recorded = nativeAnswers(c.snapshot, [""])[0] ?? "null";
  const ids = (/** @type {string} */ key) => listedIds(recorded, key);
  const few = (/** @type {string[]} */ xs) => (c.large ? xs.slice(0, 3) : xs);
  // Details at a what-if need one the engine accepts (a refused one answers a problem first).
  const candidates = c.specs.filter((x) => x !== "").slice(0, 8);
  const accepted = nativeAnswers(c.snapshot, candidates);
  const firstWhatif = candidates.find((_, i) => !isProblem(accepted[i])) ?? "";
  return [
    ...c.specs.map((whatif) => req({ whatif })),
    req({ whatif: "" }),
    ...few(c.specs.slice(1, 6)).map((whatif) => req({ whatif })),
    ...few(ids("actions")).map((action) => req({ whatif: "", action })),
    ...few(ids("actions"))
      .slice(0, 2)
      .map((action) => req({ whatif: firstWhatif, action })),
    ...few(ids("experiments")).map((id) => req({ whatif: "", details: `experiment:${id}` })),
    ...few(ids("claims")).map((id) => req({ whatif: "", details: `claim:${id}` })),
    ...few(ids("facts")).map((id) => req({ whatif: firstWhatif, details: `fact:${id}` })),
    req({ whatif: "", action: "plan:C9" }),
    req({ whatif: "", details: "E9" }),
    req({ whatif: "", details: "experiment:E9" }),
    req({ whatif: "ZZ=proved", action: "x", details: "y" }),
    req({ whatif: "", action: "x", details: "y" }),
    '{"whatif":1}',
    "not json",
    req({ whatif: "" }),
  ];
}

/** The what-if spec an envelope shows (its overrides, in order). @param {unknown} env */
export const specOf = (env) =>
  isJson(env)
    ? records(env["overrides"])
        .map((o) => `${String(o["fact"])}=${String(o["status"])}`)
        .join(",")
    : "";

/** The recorded envelope's one-click actions, each as the what-if its expansion shows (actions
 * carry references alone, kernel.md V-env: the native engine expands them).
 * @param {string} snapshot */
function actionSpecs(snapshot) {
  const actions = listedIds(nativeAnswers(snapshot, [""])[0] ?? "null", "actions");
  const expanded = nativeRequests(
    snapshot,
    actions.map((action) => req({ whatif: "", action })),
  );
  return expanded.map((text) => specOf(JSON.parse(text))).filter((spec) => spec !== "");
}

/** Classes a random draw would rarely produce (`kernel.md` E-wasm). @param {string} f */
function fixedSpecs(f) {
  return [
    `${f}=checked\u0000`,
    "\u0000",
    `\u0000${f}=checked`,
    `${f}=chécked`,
    `${f}=checked\u{1F600}`,
    `${f}=checked\u0085`,
    `${f}=checked\u202e`,
    `${f}\u202e=checked`,
    `${f}=checked,${f}=checked`,
    `${f}=checked,${f}=open`,
    ",",
    `${f}=checked,,`,
    `,${f}=open`,
    f,
    "=",
    `${f}=`,
    `=${f}`,
    `${f}=checked=proved`,
    ` ${f}=checked`,
    "ZZ=proved",
    `${f}=checked,`.repeat(4000),
  ];
}

/** Seeded random stacks: 1-3 entries of a fact (sometimes none of the trace's) + any status,
 * now and then a malformed entry.
 * @param {string[]} facts @param {() => number} next @param {number} count */
function randomSpecs(facts, next, count) {
  const pick = (/** @type {string[]} */ xs) => xs[Math.floor(next() * xs.length)] ?? "";
  return Array.from({ length: count }, () => {
    const n = 1 + Math.floor(next() * 3);
    return Array.from({ length: n }, () => {
      const r = next();
      if (r < 0.05) return pick(["O2", "=open", "X=", "Q=Q=Q"]);
      const fact = r < 0.1 ? "ZZ" : pick(facts);
      return `${fact}=${pick(statuses)}`;
    }).join(",");
  });
}

/**
 * `trace` with a replay notice on each of `ids` (kernel.md § Replay, Notice): the envelope's
 * `notices` + the fact's `evidence.replay.failed`. @param {Json} trace @param {string[]} ids
 */
function withNotices(trace, ids) {
  const t = structuredClone(trace);
  for (const x of [...records(t["facts"]), ...records(t["exclusions"])]) {
    if (!ids.includes(String(x["id"]))) continue;
    const ev = isJson(x["evidence"]) ? x["evidence"] : { summary: "A planted replay." };
    ev["replay"] = { command: ["true"], failed: { date: "2026-10-31", reason: "exit 1" } };
    x["evidence"] = ev;
  }
  return t;
}

/** A receipt over one artifact, its digests planted (a snapshot carries the bindings). @param {string} path */
const planted = (path) => ({
  summary: "A planted receipt.",
  artifacts: [{ path, sha256: "cd".repeat(32) }],
  verifier: "Lean 4.35.0",
  statement: "planted",
  statementDigest: "ef".repeat(32),
});

/** The fixture with its exclusion verified (a receipt), so derived violations + exclusion
 * bindings reach the envelope. */
function verifiedExclusion() {
  const t = traceAt("tests/fixtures/synthetic.trace.json");
  for (const x of records(t["exclusions"]))
    Object.assign(x, {
      status: "proved",
      route: "lean",
      evidence: planted("proofs/Contrast.lean"),
    });
  return t;
}

/** A fact reused on subject T from `source` (`withReuses`). */
const reuseOf = (/** @type {string} */ id, /** @type {string} */ source) => ({
  id,
  subject: "T",
  kind: "instantiation",
  text: `${source} holds on the other data too.`,
  status: "open",
  route: "human-ruling",
  instantiates: source,
});

/** The feature fixture + two reuses on another subject (user ruling): I2 reuses O2 (a result: must
 * be verified, so `I2=assumed` is refused), I3 reuses O3 (a background condition: may be assumed). */
function withReuses() {
  const t = traceAt("tests/fixtures/synthetic.trace.json");
  return {
    ...t,
    subjects: [...records(t["subjects"]), { id: "T", title: "Other data", kind: "existing" }],
    facts: [...records(t["facts"]), reuseOf("I2", "O2"), reuseOf("I3", "O3")],
  };
}

/** Twenty-one experiments on one claim: above the plan search's limit (`tooLarge`). */
function wide() {
  const ids = Array.from({ length: 21 }, (_, i) => i);
  const efforts = ["hours", "days", "weeks", "months"];
  return {
    fvtrace: 1,
    analysis: { id: "wide", title: "Wide", summary: "Twenty-one experiments, one claim." },
    subjects: [{ id: "S", title: "Wide", kind: "existing" }],
    questions: [{ id: "Q", title: "Q", text: "Does it hold?" }],
    facts: [
      ...ids.map((i) => ({
        id: `F${i}`,
        subject: "S",
        kind: "numerical",
        text: `F${i} holds.`,
        status: "open",
        route: "lean",
      })),
      {
        id: "EN",
        subject: "S",
        kind: "entailment",
        text: "They entail it.",
        status: "open",
        route: "lean",
      },
    ],
    claims: [
      {
        id: "C",
        question: "Q",
        subject: "S",
        level: "estimand",
        text: "They hold.",
        needs: ids.map((i) => `F${i}`),
        entailment: "EN",
      },
    ],
    experiments: ids.map((i) => ({
      id: `E${i + 10}`,
      subject: "S",
      kind: "dry",
      effort: efforts[i % 4],
      title: `Experiment ${i}`,
      method: "Run it.",
      resources: "None.",
      success: { [`F${i}`]: "proved", EN: "proved" },
      caveat: "None.",
    })),
  };
}

/** `n` claims, each needing its own premise + reasoning fact: past about 9,600 claims a recursion with
 * one frame per claim overflows V8's stack in the page engine (native threads have 8 MB). @param {number} n */
function manyClaims(n) {
  const ids = Array.from({ length: n }, (_, i) => i);
  return {
    fvtrace: 1,
    analysis: { id: "many", title: "Many claims", summary: "One claim per premise." },
    subjects: [{ id: "S", title: "Many", kind: "existing" }],
    questions: [{ id: "Q", title: "Q", text: "Does it hold?" }],
    facts: ids.flatMap((i) => [
      {
        id: `F${i}`,
        subject: "S",
        kind: "statistical",
        text: `F${i} holds.`,
        status: "assumed",
        route: "human-ruling",
      },
      {
        id: `E${i}`,
        subject: "S",
        kind: "entailment",
        text: `E${i} holds.`,
        status: "open",
        route: "lean",
      },
    ]),
    claims: ids.map((i) => ({
      id: `C${i}`,
      question: "Q",
      subject: "S",
      level: "inferential",
      text: `Claim ${i} holds.`,
      needs: [`F${i}`],
      entailment: `E${i}`,
    })),
  };
}

/** One conditional claim on `n` assumed premises, its reasoning proved: its details' sentence quotes
 * every premise, so a recursion with one frame per premise overflows V8's stack (24,000 did).
 * @param {number} n */
function manyPremises(n) {
  const ids = Array.from({ length: n }, (_, i) => `F${i}`);
  const t = manyClaims(1);
  const [premise, reasoning] = t.facts;
  const [claim] = t.claims;
  return {
    ...t,
    facts: [
      ...ids.map((id) => ({ ...premise, id, text: `${id} holds.` })),
      { ...reasoning, status: "proved", evidence: planted("proofs/Contrast.lean") },
    ],
    claims: [{ ...claim, needs: ids }],
  };
}

/** `trace` with the review record `fvtrace review` writes (a copy): its date decodes through
 * `String.toList` + `String.ofList`. @param {Json} trace @param {string} date @returns {Json} */
const withReview = (trace, date) => ({
  ...trace,
  review: { reviewer: "A. Reviewer", date, digest: "cd".repeat(32), note: "Read every claim." },
});

/** A snapshot whose trace text D-json refuses. @param {string} trace */
const refusedTrace = (trace) =>
  JSON.stringify({
    schema: "fvtrace.snapshot/1",
    trace,
    bindings: [],
    digest: "x",
    review: "draft",
  });

/** A trace text nested deeper than D-json allows. */
const tooDeep = () => `{"fvtrace":1,"analysis":${"[".repeat(70)}${"]".repeat(70)}}`;

/** Every differential case, deterministic for `seed` (printed by the tests). @param {number} seed
 * @returns {Case[]} */
export function cases(seed) {
  const next = random(seed);
  const synthetic = traceAt("examples/synthetic/trace.json");
  const big = traceAt("examples/synthetic/trace.json");
  const analysis = big["analysis"];
  if (isJson(analysis)) analysis["summary"] = "A long summary. ".repeat(250000);
  /** @type {[string, Json, { stale?: string[], review?: string }][]} */
  const traced = [
    ["synthetic", synthetic, {}],
    ["synthetic, a stale receipt + a stale review", synthetic, { stale: ["O1"], review: "stale" }],
    ["synthetic, reviewed", synthetic, { review: "reviewed" }],
    ["self-trace", traceAt("examples/fvtrace/trace.json"), {}],
    ["feature fixture", traceAt("tests/fixtures/synthetic.trace.json"), {}],
    ["restating fixture", traceAt("tests/fixtures/restates.trace.json"), {}],
    ["verified exclusion", verifiedExclusion(), {}],
    ["feature fixture + reused facts", withReuses(), {}],
    ["verified exclusion, stale receipt", verifiedExclusion(), { stale: ["X1"] }],
    ["synthetic, replay notices on O1 + O2", withNotices(synthetic, ["O1", "O2"]), {}],
    ["verified exclusion, a replay notice on X1", withNotices(verifiedExclusion(), ["X1"]), {}],
    ["twenty-one experiments (tooLarge)", wide(), {}],
    ["a 4 MB legal trace (memory growth)", big, {}],
    ["12,000 claims (past the wasm call depth)", manyClaims(12000), {}],
    ["a claim on 24,000 premises (past the wasm call depth)", manyPremises(24000), {}],
    [
      "synthetic, its review record (reviewed)",
      withReview(synthetic, "2026-10-23"),
      { review: "reviewed" },
    ],
    [
      "synthetic, its review record (stale) + a stale receipt",
      withReview(synthetic, "2026-01-31"),
      { stale: ["O1"], review: "stale" },
    ],
    [
      "feature fixture, its review record (reviewed)",
      withReview(traceAt("tests/fixtures/synthetic.trace.json"), "1999-12-01"),
      { review: "reviewed" },
    ],
  ];
  /** @type {Case[]} */
  const out = traced.map(([name, trace, opts]) => {
    const snapshot = snapshotOf(trace, opts);
    const facts = factIds(trace);
    const first = facts[0] ?? "O1";
    const conflicting = name.startsWith("verified exclusion")
      ? ["O4=assumed,O5=assumed"]
      : name.includes("reused facts")
        ? ["I2=assumed", "I3=assumed", "I2=tested,I3=assumed"]
        : [];
    // The large cases keep to a few specs: each one is a full evaluation of a large trace in both
    // engines (one load answers them all).
    if (name.startsWith("a 4 MB"))
      return { name, snapshot, specs: ["", "O2=checked,EN2=proved", "ZZ=proved", ""], large: true };
    if (name.startsWith("12,000 claims"))
      return { name, snapshot, specs: ["", "E0=proved"], large: true };
    if (name.startsWith("a claim on"))
      return { name, snapshot, specs: ["", "F0=open"], large: true };
    return {
      name,
      snapshot,
      specs: [
        "",
        ...actionSpecs(snapshot),
        ...conflicting,
        ...fixedSpecs(first),
        ...randomSpecs(facts, next, 40),
        "",
      ],
    };
  });
  /** @type {[string, string][]} */
  const refused = [
    ["a trace nested deeper than D-json allows", refusedTrace(tooDeep())],
    ["a trace above 16 MiB", refusedTrace(" ".repeat(16 * 1024 * 1024 + 1))],
    ["a damaged snapshot", '{"schema":"fvtrace.snapshot/1"}'],
    ["a review date outside the calendar", snapshotOf(withReview(synthetic, "2026-13-01"))],
  ];
  for (const [name, snapshot] of refused) out.push({ name, snapshot, specs: ["", "O1=proved"] });
  return out;
}
