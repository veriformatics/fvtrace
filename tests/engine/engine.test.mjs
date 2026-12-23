// The page engine's differential test in Node (`.agent/contracts/kernel.md` E-wasm): the
// WebAssembly build, run by the page's own loader (`web/engine.js`) from an exported page's engine
// block, answers every case byte for byte as the native engine does (`fvtrace-tests
// --answer-snapshot`). Headless Chromium runs the same cases: tests/e2e/engine.spec.js.
import assert from "node:assert/strict";
import { test } from "node:test";
import { startEngine } from "../../web/engine.js";
import {
  cases,
  engineOfPage,
  exportedPage,
  listedIds,
  nativeRequests,
  pageCase,
  requestsFor,
  specOf,
} from "./cases.mjs";

/** @param {unknown} v @returns {v is Record<string, unknown>} */
const isRecord = (v) => typeof v === "object" && v !== null && !Array.isArray(v);

const seed = Number(process.env["FVTRACE_ENGINE_SEED"] ?? "20261022");

/** Fails unless the page's engine answered `want`, naming where the texts part.
 * @param {string} got @param {string} want @param {string} where */
function same(got, want, where) {
  if (got === want) return;
  let at = 0;
  while (at < got.length && got[at] === want[at]) at++;
  const near = (/** @type {string} */ t) => JSON.stringify(t.slice(at, at + 60));
  assert.fail(`${where}: answers differ at ${at}: wasm ${near(got)} vs native ${near(want)}`);
}

void test(`the exported page's engine answers every request as the native engine does (seed ${seed})`, async () => {
  const html = exportedPage();
  const base64 = engineOfPage(html);
  const all = [pageCase(html), ...cases(seed)];
  let answers = 0;
  let expansions = 0;
  // A panic (`fd_write`, routed to the console) returns a default value, which may still give the
  // native answer: equal bytes alone would miss it.
  /** @type {string[]} */
  const said = [];
  const original = console.error;
  console.error = (/** @type {unknown[]} */ ...args) => void said.push(args.join(" "));
  try {
    // One instance per snapshot: a refused snapshot ends its engine (E-state).
    const engines = await Promise.all(all.map(() => startEngine(base64)));
    for (const [k, c] of all.entries()) {
      const engine = engines[k];
      if (!engine) throw new Error("no engine");
      const problem = engine.load(c.snapshot);
      if (problem !== null) {
        assert.equal(problem, nativeRequests(c.snapshot, [])[0], `${c.name}: load refusal`);
        assert.deepEqual(said, [], `${c.name}: load refusal`);
        answers++;
        continue;
      }
      const requests = requestsFor(c);
      const native = nativeRequests(c.snapshot, requests);
      const recorded = native[requests.indexOf(JSON.stringify({ whatif: "" }))] ?? "null";
      const listed = new Set(listedIds(recorded, "actions"));
      /** Each action expanded from the recorded view, with its envelope. @type {[string, string][]} */
      const expanded = [];
      requests.forEach((r, i) => {
        const where = `${c.name}, request ${r.slice(0, 80)}`;
        const want = native[i] ?? "";
        /** @type {string} */
        let wasm;
        try {
          wasm = engine.request(r);
        } catch (e) {
          assert.fail(`${where}: the engine failed (${String(e)})`);
        }
        same(wasm, want, where);
        assert.deepEqual(said, [], where);
        answers++;
        /** @type {unknown} */
        const asked = JSON.parse(r.startsWith("{") ? r : "null");
        if (!isRecord(asked)) return;
        // An item of the envelope at an accepted view answers its details, not a refusal: a
        // comparison of two refusals would leave the details unexercised.
        const item = asked["details"];
        if (
          typeof item === "string" &&
          /^(experiment|claim|fact):/.test(item) &&
          !item.endsWith(":E9")
        )
          assert.match(want, /"schema": "fvtrace\.details\/1"/, `${c.name}: ${item}`);
        const action = asked["action"];
        if (typeof action !== "string" || asked["whatif"] !== "" || !listed.has(action)) return;
        // Two equal refusals of an action that the envelope lists would pass the comparison above.
        assert.match(want, /"schema": "fvtrace\.evaluation\/2"/, `${c.name}: action ${action}`);
        expanded.push([action, want]);
      });
      // V-action: each action's envelope = the envelope at the what-if it expands to.
      const specs = expanded.map(([, envelope]) => specOf(JSON.parse(envelope)));
      const bySpec = nativeRequests(
        c.snapshot,
        specs.map((whatif) => JSON.stringify({ whatif })),
      );
      expanded.forEach(([action, envelope], i) => {
        same(envelope, bySpec[i] ?? "", `${c.name}: action ${action} vs the what-if ${specs[i]}`);
        expansions++;
      });
    }
    // kernel.md E-wasm: nothing on standard error over the whole run, the last load included.
    assert.deepEqual(said, [], "the whole run");
  } finally {
    console.error = original;
  }
  assert.ok(expansions > all.length, `only ${expansions} actions expanded`);
  console.log(
    `engine differential (Node): ${answers} answers on ${all.length} snapshots equal, ${expansions} actions = their what-ifs, seed ${seed}`,
  );
});
