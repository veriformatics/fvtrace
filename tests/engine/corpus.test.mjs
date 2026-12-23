// The `page` fuzz target's inputs (`tests/fuzz/page/`) through the bridge that its campaigns drive
// (`c/page_engine.c`), here as the page ships it: gate stage `fuzz` replays them on the Lean entries
// alone, so a fault of the bridge would pass there. Raw bytes, as the campaigns feed them: a page
// passes strings, and the bridge must hold for any bytes.
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { test } from "node:test";
import { startEngine } from "../../web/engine.js";
import { call, engineOfPage, exportedPage, nativeRequests, root } from "./cases.mjs";

const block = engineOfPage(exportedPage());
const folder = new URL("tests/fuzz/page/", root);
const files = readdirSync(folder).toSorted();
const realInstantiate = WebAssembly.instantiate.bind(WebAssembly);

/** A started engine's own exports, past the loader's strings, + how often it has written: the loader
 * tells the console of whole lines, and of the rest at its own calls alone.
 * @returns {Promise<{ exports: WebAssembly.Exports, written: () => number }>} */
async function started() {
  let writes = 0;
  /** @type {WebAssembly.Exports | undefined} */
  let exports;
  const kept = async (
    /** @type {BufferSource} */ bytes,
    /** @type {WebAssembly.Imports} */ imports,
  ) => {
    const wasi = imports["wasi_snapshot_preview1"];
    const write = wasi?.["fd_write"];
    if (!wasi || typeof write !== "function") throw new Error("the loader provides no fd_write");
    const made = await realInstantiate(bytes, {
      ...imports,
      wasi_snapshot_preview1: {
        ...wasi,
        fd_write: (/** @type {number[]} */ ...args) => {
          writes++;
          return /** @type {unknown} */ (Reflect.apply(write, undefined, args));
        },
      },
    });
    exports = made.instance.exports;
    return made;
  };
  Reflect.set(WebAssembly, "instantiate", kept);
  try {
    await startEngine(block);
  } finally {
    Reflect.set(WebAssembly, "instantiate", realInstantiate);
  }
  if (!exports) throw new Error("the loader made no instance");
  return { exports, written: () => writes };
}

/** One call of the bridge: bytes in, the bytes of its answer out.
 * @param {WebAssembly.Exports} exports @param {string} name @param {Uint8Array} input */
function pass(exports, name, input) {
  const memory = exports["memory"];
  if (!(memory instanceof WebAssembly.Memory)) throw new Error("no memory");
  const at = call(exports, "fvtrace_alloc")(input.length + 1) >>> 0;
  const lengthAt = call(exports, "fvtrace_alloc")(4) >>> 0;
  assert.ok(at !== 0 && lengthAt !== 0, "out of memory");
  new Uint8Array(memory.buffer, at, input.length).set(input);
  const out = call(exports, name)(at, input.length, lengthAt) >>> 0;
  assert.notEqual(out, 0, `${name} answered NULL`);
  const length = new DataView(memory.buffer).getUint32(lengthAt, true);
  const answer = Buffer.from(new Uint8Array(memory.buffer, out, length));
  for (const p of [at, lengthAt, out]) call(exports, "fvtrace_free")(p);
  return answer;
}

/** The text of `bytes`, or null when they are not UTF-8. @param {Uint8Array} bytes */
function textOf(bytes) {
  try {
    return new TextDecoder("utf-8", { fatal: true, ignoreBOM: true }).decode(bytes);
  } catch {
    return null;
  }
}

const seen = { refused: 0, answered: 0, bytes: 0 };
for (const file of files)
  void test(`the bridge answers fuzz input page/${file}`, async () => {
    const input = readFileSync(new URL(file, folder));
    const nul = input.indexOf(0);
    const snapshot = nul < 0 ? input : input.subarray(0, nul);
    const request = nul < 0 ? Buffer.alloc(0) : input.subarray(nul + 1);
    const { exports, written } = await started();
    const problem = pass(exports, "fvtrace_load", snapshot);
    const answer = problem.length > 0 ? problem : pass(exports, "fvtrace_answer", request);
    assert.ok(answer.length > 0, "an empty answer");
    if (problem.length > 0) seen.refused++;
    else seen.answered++;
    const texts = [textOf(snapshot), textOf(request)];
    const [snapshotText, requestText] = texts;
    if (typeof snapshotText === "string" && typeof requestText === "string") {
      const [want] = nativeRequests(snapshotText, problem.length > 0 ? [] : [requestText]);
      assert.equal(answer.toString("utf8"), want, "the native engine answers otherwise");
    } else seen.bytes++;
    assert.equal(written(), 0, "output of the engine");
  });

void test("the inputs reach a refused snapshot, an answer + bytes that are no text", () => {
  assert.ok(seen.refused > 0 && seen.answered > 0 && seen.bytes > 0, JSON.stringify(seen));
});
