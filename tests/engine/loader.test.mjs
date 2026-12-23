// The page's loader (`web/engine.js`, kernel.md E-abi + E-sec), observed at its boundary with the
// instance: every answer frees what it allocated plus the engine's output; after a failure no call
// enters the instance; a panic line from the engine reaches the console.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { EngineError, startEngine } from "../../web/engine.js";
import { engineOfPage, exportedPage, root, snapshotOfPage } from "./cases.mjs";

const html = exportedPage();
const block = engineOfPage(html);
const snapshot = snapshotOfPage(html);
const realInstantiate = WebAssembly.instantiate.bind(WebAssembly);

// wasm.md Determinism: the block = gzip with no time, name or comment (the build's
// `gzip.compress(…, mtime=0)`), so one module gives one block, whenever and wherever it is built.
void test("the engine block is gzip with no time, name or comment", () => {
  const gz = Buffer.from(block, "base64");
  assert.deepEqual([...gz.subarray(0, 3)], [0x1f, 0x8b, 8], "gzip header, deflate");
  assert.equal((gz[3] ?? 0xff) & 0x1c, 0, "FLG: no extra field, name or comment");
  assert.equal(gz.readUInt32LE(4), 0, "MTIME = 0");
});

/** @param {WebAssembly.Exports} real @param {string} name @returns {(...args: number[]) => number} */
function call(real, name) {
  const f = real[name];
  if (typeof f !== "function") throw new Error(`no ${name}`);
  return (...args) => {
    /** @type {unknown} */
    const r = Reflect.apply(f, undefined, args);
    return typeof r === "number" ? r : 0;
  };
}

/** Starts the engine through a recording proxy of its exports; evaluate call number `nullAt`
 * (1-based) answers NULL. @param {number} [nullAt] */
async function recorded(nullAt = 0) {
  /** @type {string[]} */
  const calls = [];
  /** @type {Set<number>} */
  const allocated = new Set();
  const counts = { outputs: 0, evaluations: 0 };
  /** @type {{ real?: WebAssembly.Exports, imports?: WebAssembly.Imports }} */
  const seen = {};
  const proxy = async (
    /** @type {BufferSource} */ bytes,
    /** @type {WebAssembly.Imports} */ imports,
  ) => {
    const { module, instance } = await realInstantiate(bytes, imports);
    const real = instance.exports;
    Object.assign(seen, { real, imports });
    const exports = {
      ...real,
      fvtrace_alloc: (/** @type {number} */ n) => {
        calls.push("alloc");
        const at = call(real, "fvtrace_alloc")(n);
        allocated.add(at);
        return at;
      },
      fvtrace_free: (/** @type {number} */ at) => {
        calls.push("free");
        if (!allocated.delete(at)) counts.outputs++;
        return call(real, "fvtrace_free")(at);
      },
      fvtrace_answer: (/** @type {number[]} */ ...args) => {
        calls.push("answer");
        counts.evaluations++;
        return counts.evaluations === nullAt ? 0 : call(real, "fvtrace_answer")(...args);
      },
    };
    return { module, instance: { exports } };
  };
  Reflect.set(WebAssembly, "instantiate", proxy);
  try {
    return { engine: await startEngine(block), calls, allocated, counts, seen };
  } finally {
    Reflect.set(WebAssembly, "instantiate", realInstantiate);
  }
}

const sorted = (/** @type {string[]} */ names) => names.toSorted().join(" ");

// The build's link check (E-build) and the loader name the same imports: one that the check lets in
// beyond these would stop the page's engine at its start.
void test("the link check allows exactly the imports that the loader provides", async () => {
  const provided = Object.entries((await recorded()).seen.imports ?? {});
  const source = readFileSync(new URL("FvtraceWasm/Binary.lean", root), "utf8");
  const allowed = /\ndef allowedImports [^]*?\n\n/.exec(source)?.[0] ?? "";
  assert.equal(
    sorted([...allowed.matchAll(/"([^"]+)"/g)].map((m) => m[1] ?? "")),
    sorted(provided.flatMap(([module, functions]) => [module].concat(Object.keys(functions)))),
  );
});

void test("every call frees its two buffers and the engine's output", async () => {
  const r = await recorded();
  assert.equal(r.engine.load(snapshot), null);
  const n = 20;
  for (let i = 0; i < n; i++)
    r.engine.request(JSON.stringify({ whatif: i % 2 ? "O2=checked,EN2=proved" : "ZZ=x" }));
  assert.equal(r.calls.filter((c) => c === "alloc").length, 2 * (n + 1));
  assert.equal(r.calls.filter((c) => c === "free").length, 3 * (n + 1));
  assert.equal(r.allocated.size, 0, "a loader buffer was not freed");
  assert.equal(r.counts.outputs, n + 1, "an engine output was not freed");
});

void test("after a NULL answer no call enters the instance, a free included", async () => {
  const r = await recorded(1);
  assert.equal(r.engine.load(snapshot), null);
  assert.throws(() => r.engine.request(JSON.stringify({ whatif: "O2=checked" })), EngineError);
  const afterNull = () => r.calls.slice(r.calls.indexOf("answer") + 1);
  assert.deepEqual(afterNull(), []);
  assert.throws(() => r.engine.request(JSON.stringify({ whatif: "" })), EngineError);
  assert.deepEqual(afterNull(), []);
  assert.throws(() => r.engine.load(snapshot), EngineError);
  assert.deepEqual(afterNull(), []);
});

void test("what the engine writes reaches the console, its last line without a line end too", async () => {
  const r = await recorded();
  const real = r.seen.real;
  const wasi = r.seen.imports?.["wasi_snapshot_preview1"];
  const memory = real?.["memory"];
  const write = wasi?.["fd_write"];
  if (!real || !(memory instanceof WebAssembly.Memory) || typeof write !== "function")
    throw new Error("no instance");
  // Two writes split the "é" of the last line between its two bytes.
  const text = new TextEncoder().encode("PANIC planted\nrest é");
  const cut = text.length - 1;
  const at = call(real, "fvtrace_alloc")(text.length + 12);
  const iov = at + text.length;
  new Uint8Array(memory.buffer, at, text.length).set(text);
  const view = new DataView(memory.buffer);
  view.setUint32(iov, at, true);
  view.setUint32(iov + 4, cut, true);
  /** @type {string[]} */
  const lines = [];
  const original = console.error;
  console.error = (/** @type {unknown[]} */ ...args) => void lines.push(args.join(" "));
  try {
    /** @type {unknown} */
    const errno = Reflect.apply(write, undefined, [2, iov, 1, iov + 8]);
    assert.equal(errno, 0);
    assert.equal(new DataView(memory.buffer).getUint32(iov + 8, true), cut);
    assert.deepEqual(lines, ["fvTrace engine: PANIC planted"]);
    view.setUint32(iov, at + cut, true);
    view.setUint32(iov + 4, 1, true);
    Reflect.apply(write, undefined, [2, iov, 1, iov + 8]);
    // The rest is reported once the call that wrote it is over.
    assert.equal(r.engine.load(snapshot), null);
  } finally {
    console.error = original;
  }
  assert.deepEqual(lines, ["fvTrace engine: PANIC planted", "fvTrace engine: rest é"]);
});
