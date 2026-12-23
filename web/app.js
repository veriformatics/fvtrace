// Claim circuits. The GUI displays what the fvTrace engine computed (the evaluation envelope)
// and derives no verdict itself. A what-if goes to the engine and may stack: served
// (`fvtrace serve`), the engine is the server; exported (`fvtrace export --html`), it is the
// engine compiled to WebAssembly inside the page (`engine.js`), which starts in the background
// while the precomputed recorded envelope shows. The address hash holds the view, so a scenario
// can be shared or reloaded.

import { circuit, claimSig, drawnFacts, lamp, markCard, switchSvg } from "./circuit.js";
import { byId, byIdAs, fill, h } from "./dom.js";
import { EngineError } from "./engine.js";
import {
  DecodeError,
  decodeDetails,
  decodeEnvelope,
  decodeExported,
  decodeProblem,
} from "./envelope.js";
import { entriesOf, results, search } from "./find.js";
import { LazyList, showIn } from "./lazy.js";
import { lookupsOf } from "./lookups.js";
import {
  blockerRow,
  checkRow,
  experimentRow,
  groupTitle,
  inspector,
  markRow,
  noExperiments,
  noWork,
  noticeLine,
  openFactRow,
  openFactSig,
  textRow,
  workRow,
  workSig,
} from "./panels.js";
import { endTour, pressable, startTour } from "./tour.js";
import { count, statuses, supposedAs, verdictMeanings, verdicts, word } from "./words.js";

/** @typedef {import("./envelope.js").Envelope} Envelope */
/** @typedef {import("./envelope.js").Claim} Claim */
/** @typedef {import("./envelope.js").State} State */
/** @typedef {import("./lazy.js").Row} Row */
/** @typedef {{ kind: "fact" | "claim" | "experiment", id: string }} Selection */
/** @typedef {{ whatif: string, action?: string, details?: string }} Request */
/** @typedef {{ kind: "envelope", value: Envelope } |
 * { kind: "details", value: import("./envelope.js").Details } |
 * { kind: "problem", value: { kind: string, message: string } }} Answer */
/** The selection's details for the shown view (kernel.md V-details): pending, ready, refused, or
 * unavailable (the page's engine cannot run).
 * @typedef {{ item: string, state: "pending" | "ready" | "problem" | "off" | "stopped",
 *   value?: import("./envelope.js").Details, message?: string }} DetailsView */

/** The view: what-if (the spec sent to the engine + the overrides it accepted), question,
layout, selection, experiment filter. */
const view = {
  spec: "",
  /** @type {Map<string, string>} */
  whatif: new Map(),
  question: "",
  layout: /** @type {"circuits" | "text"} */ ("circuits"),
  /** @type {Selection | undefined} */
  selection: undefined,
  filter: /** @type {"all" | "dry" | "wet"} */ ("all"),
};

/** @type {Envelope | undefined} */
let env;
/** The shown envelope's lookups, built once when the page adopts it (U-lookups). */
/** @type {import("./lookups.js").Lookups | undefined} */
let ix;
/** Request numbers (U-coalesce): an answer older than the newest request of its kind is dropped. */
let evaluations = 0;
let detailsAsked = 0;
/** One evaluation in flight; the newest one waiting behind it resumes when it settles. */
let flying = false;
/** @type {(() => void) | undefined} */
let queued;
/** The shown view is out of date (V-serve `view`) while a newer evaluation runs: that one brings
 * the new view (`adopt` clears this), or its end evaluates the shown what-if again. */
let outdated = false;
/** The what-if a symbol click or reset asked for, until its answer settles: a later click stacks
 * onto it, not onto the shown one, so fast clicks accumulate (E-gui). An action or a linked
 * what-if clears it (their what-if is the engine's to name). */
/** @type {Map<string, string> | undefined} */
let requested;
/** The view the shown envelope read (served: `X-Fvtrace-View`), sent with each details request. */
/** @type {string | undefined} */
let shownView;
/** @type {DetailsView | undefined} */
let details;
/** The excluded pairs of the shown claims that have some (claim details, kernel.md V-details),
 * asked for once a card that has some is on screen. */
/** @type {Map<string, string[]>} */
let excludedPairs = new Map();
/** @type {Set<string>} */
let pairsAsked = new Set();
const island = document.getElementById("fvtrace-data");

const engineFailed =
  "This browser cannot run the what-ifs on this page, so it shows the facts as recorded.";
const engineStopped =
  "You pressed Stop, so this page shows the facts as recorded. To run what-ifs again, reload the page.";
/** The notice once the page's engine has ended: failed, or stopped by the reader (Stop). */
let engineNotice = engineFailed;

// Served: the run's token, offered once in the address (`#token=…`), then kept in this origin's
// storage. An origin includes the port, so no other server on this computer reads it (a cookie
// would reach every one of them).
const tokenKey = "fvtrace-token";
/** A token from the address, until the server accepts it (another site may link `#token=junk`).
 * @type {string | undefined} */
let offered;
/** The token where storage is off. @type {string | undefined} */
let kept;

function storedToken() {
  try {
    return localStorage.getItem(tokenKey) ?? kept;
  } catch {
    return kept;
  }
}

/** @param {string} token */
function keepToken(token) {
  kept = token;
  try {
    localStorage.setItem(tokenKey, token);
  } catch {
    // Storage off: the token lasts for this page alone.
  }
}

/** Drops a refused token, so later requests stop sending it; a token that another tab stored
 * since (a newer run's) stays.
 * @param {string} token */
function forgetToken(token) {
  if (kept === token) kept = undefined;
  try {
    if (localStorage.getItem(tokenKey) === token) localStorage.removeItem(tokenKey);
  } catch {
    // Storage off: `kept` was the only copy.
  }
}

/** Takes the token out of the address before anything reads or pushes the hash, so no history
 * entry keeps it. */
function takeToken() {
  const p = new URLSearchParams(location.hash.slice(1));
  const token = p.get("token");
  if (token === null) return;
  offered = token;
  p.delete("token");
  const rest = p.toString();
  history.replaceState(null, "", rest ? `#${rest}` : `${location.pathname}${location.search}`);
}
/** The exported page's engine, started once; after any failure it is never called again. */
/** @type {Promise<{ request: (text: string) => Promise<string> }> | undefined} */
let engineStart;
/** The page engine's requests, in order (`ask`). @type {Promise<void>} */
let engineQueue = Promise.resolve();
let engineDead = false;
let stopEngine = () => {};
/** Ends the page's engine as a failure would (Stop); set once its Worker exists. */
let haltEngine = () => {};
/** An older export's `#action=…` link, translated once the recorded envelope is known. */
/** @type {string | undefined} */
let legacyAction;

/** The snapshot as the engine reads it: its block's text (kernel.md E-page). */
const snapshotText = document.getElementById("fvtrace-snapshot")?.textContent ?? "";

/** The engine's Worker, made from the page's own worker block through the one Trusted Types
 * policy the page's CSP names; the policy accepts that URL alone (kernel.md E-page, E-sec). */
function makeWorker() {
  // A page without WebAssembly has no worker that runs it: no worker is started.
  if (typeof WebAssembly !== "object" || typeof DecompressionStream !== "function")
    throw new EngineError("this browser lacks WebAssembly or DecompressionStream");
  const made = URL.createObjectURL(
    new Blob([document.getElementById("fvtrace-worker")?.textContent ?? ""], {
      type: "text/javascript",
    }),
  );
  /** @type {unknown} */
  let url = made;
  /** @type {unknown} */
  const tt = Reflect.get(globalThis, "trustedTypes");
  /** @type {unknown} */
  const create =
    typeof tt === "object" && tt !== null ? Reflect.get(tt, "createPolicy") : undefined;
  if (typeof create === "function") {
    /** @type {unknown} */
    const policy = Reflect.apply(create, tt, [
      "fvtrace-engine",
      {
        createScriptURL: (/** @type {string} */ u) => {
          if (u !== made) throw new TypeError("only the page's own worker runs");
          return u;
        },
      },
    ]);
    /** @type {unknown} */
    const toUrl =
      typeof policy === "object" && policy !== null
        ? Reflect.get(policy, "createScriptURL")
        : undefined;
    if (typeof toUrl === "function") url = Reflect.apply(toUrl, policy, [made]);
  }
  /** @type {unknown} */
  const worker = Reflect.construct(Worker, [url]);
  if (!(worker instanceof Worker)) throw new EngineError("the engine's worker did not start");
  return worker;
}

/** The page's engine in its Worker (user ruling): started, loaded with the page's snapshot once
 * (kernel.md E-state), then answering requests by message; any failure ends it. */
function engine() {
  engineStart ??= (async () => {
    const worker = makeWorker();
    stopEngine = () => worker.terminate();
    let next = 0;
    /** @type {Map<number, { resolve: (v: string | null) => void, reject: (e: Error) => void }>} */
    const waiting = new Map();
    /** @param {Error} e */
    const failAll = (e) => {
      engineDead = true;
      stopEngine();
      for (const w of waiting.values()) w.reject(e);
      waiting.clear();
      if (exported) engineFailure(exported);
    };
    worker.addEventListener("message", (/** @type {MessageEvent} */ event) => {
      /** @type {unknown} */
      const data = event.data;
      if (typeof data !== "object" || data === null) return;
      /** @type {unknown} */
      const id = Reflect.get(data, "id");
      const w = typeof id === "number" ? waiting.get(id) : undefined;
      if (!w || typeof id !== "number") return;
      waiting.delete(id);
      /** @type {unknown} */
      const failed = Reflect.get(data, "failed");
      /** @type {unknown} */
      const value = Reflect.get(data, "value");
      if (typeof failed === "string") w.reject(new EngineError(failed));
      else if (typeof value === "string" || value === null) w.resolve(value);
      else w.reject(new EngineError("the engine answered no text"));
    });
    haltEngine = () => failAll(new EngineError("the reader stopped the engine"));
    worker.addEventListener("error", () => failAll(new EngineError("the engine's worker failed")));
    worker.addEventListener("messageerror", () =>
      failAll(new EngineError("the engine's worker failed")),
    );
    /** @param {"start" | "load" | "request"} op @param {string} arg
     * @returns {Promise<string | null>} */
    const call = (op, arg) =>
      new Promise((resolve, reject) => {
        if (engineDead) {
          reject(new EngineError("the engine stopped earlier"));
          return;
        }
        const id = next++;
        waiting.set(id, { resolve, reject });
        worker.postMessage({ id, op, arg }, []);
      });
    // Both posted at once: the worker takes them in order, and the snapshot's load need not wait
    // for this thread to read the start's reply (it is busy with the page's first view).
    const started = call("start", document.getElementById("fvtrace-engine")?.textContent ?? "");
    const loaded = call("load", snapshotText);
    const [, problem] = await Promise.all([started, loaded]);
    if (problem !== null) throw new EngineError("the engine refused the page's snapshot");
    return {
      /** @param {string} text */
      request: async (text) => {
        const answer = await call("request", text);
        if (answer === null) throw new EngineError("the engine answered no text");
        return answer;
      },
    };
  })();
  return engineStart;
}

// Exported: the engine starts before this page parses its data block, so its start-up runs beside
// the page's first view (a click during start-up waits for both, U-time).
if (island)
  engine().catch(() => {
    engineDead = true;
    if (exported) engineFailure(exported);
  });
/** @type {ReturnType<typeof decodeExported> | undefined} */
let exported;
/** @type {string | undefined} */
let exportDamage;
if (island) {
  try {
    /** @type {unknown} */
    const json = JSON.parse(island.textContent ?? "null");
    exported = decodeExported(json);
  } catch (e) {
    exportDamage = `This page is damaged (${e instanceof Error ? e.message : String(e)}).`;
  }
}

/** @param {Map<string, string>} w */
function whatifSpec(w) {
  return [...w].map(([f, st]) => `${f}=${st}`).join(",");
}

/** @param {string | undefined} k @returns {k is Selection["kind"]} */
function isKind(k) {
  return k === "fact" || k === "claim" || k === "experiment";
}

// The engine judges a linked what-if as written: duplicates or malformed entries come back as a
// what-if problem, shown to the user, never repaired here.
function readHash() {
  const p = new URLSearchParams(location.hash.slice(1));
  view.spec = p.get("whatif") ?? "";
  requested = undefined;
  legacyAction = p.has("whatif") ? undefined : (p.get("action") ?? undefined);
  view.question = p.get("q") ?? "";
  view.layout = p.get("view") === "text" ? "text" : "circuits";
  const sel = /^(fact|claim|experiment):(.+)$/.exec(p.get("select") ?? "");
  const kind = sel?.[1];
  view.selection = sel?.[2] && isKind(kind) ? { kind, id: sel[2] } : undefined;
  const f = p.get("filter");
  view.filter = f === "dry" || f === "wet" ? f : "all";
}

/** @param {boolean} [replace] replaces the current entry (a view that never showed) */
function writeHash(replace = false) {
  const p = new URLSearchParams();
  if (view.spec) p.set("whatif", view.spec);
  if (view.question) p.set("q", view.question);
  if (view.layout === "text") p.set("view", "text");
  if (view.selection) p.set("select", `${view.selection.kind}:${view.selection.id}`);
  if (view.filter !== "all") p.set("filter", view.filter);
  const hash = p.toString();
  if (hash === location.hash.slice(1)) return;
  if (replace) history.replaceState(null, "", hash ? `#${hash}` : "#");
  else history.pushState(null, "", hash ? `#${hash}` : "#");
}

/** @param {string} message */
function showError(message) {
  const el = byId("error");
  el.textContent = message;
  el.hidden = false;
}

/** The find route's entries for the shown envelope, made on its first search. */
/** @type {import("./find.js").Entry[] | undefined} */
let entries;

/** Makes `e` the shown envelope, its lookups built once (U-lookups). */
function adopt(/** @type {Envelope} */ e) {
  env = e;
  ix = lookupsOf(e);
  entries = undefined;
  excludedPairs = new Map();
  pairsAsked = new Set();
  outdated = false;
  generation++;
}

/** Adopted envelopes so far: an item answer asked for an earlier one is dropped (U-select). */
let generation = 0;

/** An exported page's recorded view: its first paint, and its view after any engine failure. */
function showRecorded(/** @type {NonNullable<typeof exported>} */ ex) {
  adopt(decodeEnvelope(ex.recorded));
  view.whatif = new Map();
  render();
}

/** The page's engine failed: the recorded view for the rest of the session. */
function engineFailure(/** @type {NonNullable<typeof exported>} */ ex) {
  engineDead = true;
  stopEngine();
  requested = undefined;
  view.spec = "";
  writeHash();
  showRecorded(ex);
  showError(engineNotice);
  // The selection's detail sections say that the engine cannot answer.
  void loadDetails();
}

/** Requests still running (U-busy): the page reads as busy from a request's start, shows that it
 * is working once a request runs past 1 s, and in an exported page offers Stop past 10 s (Nielsen:
 * past 1 s a sign, past 10 s a way to interrupt; the engine reports no progress to show). */
let running = 0;
/** @type {ReturnType<typeof setTimeout> | undefined} */
let workingTimer;
/** @type {ReturnType<typeof setTimeout> | undefined} */
let stopTimer;
/** @param {1 | -1} delta */
function busy(delta) {
  running += delta;
  if (running > 0) document.body.setAttribute("aria-busy", "true");
  else document.body.removeAttribute("aria-busy");
  if (running > 0 && workingTimer === undefined)
    workingTimer = setTimeout(() => {
      byId("working").hidden = false;
    }, 1000);
  if (running > 0 && exported && !engineDead && stopTimer === undefined)
    stopTimer = setTimeout(() => {
      byId("stop").hidden = engineDead;
    }, 10_000);
  if (running === 0) {
    clearTimeout(workingTimer);
    clearTimeout(stopTimer);
    workingTimer = undefined;
    stopTimer = undefined;
    byId("working").hidden = true;
    byId("stop").hidden = true;
  }
}

/**
 * The answer to `request` (kernel.md V-request: envelope, details or problem) + the view it read:
 * from the page's engine, or the server's answer route (`shown` = the view the page shows).
 * @param {Request} request @param {string} [shown]
 * @returns {Promise<{ answer: Answer, view: string | undefined }>}
 */
async function ask(request, shown) {
  busy(1);
  try {
    return await answerOf(request, shown);
  } finally {
    busy(-1);
  }
}

/** @param {unknown} json @param {Request} request @returns {Answer} */
function decodeAnswer(json, request) {
  const problem = decodeProblem(json);
  if (problem) return { kind: "problem", value: problem };
  if (request.details !== undefined)
    return { kind: "details", value: decodeDetails(json, request.details) };
  return { kind: "envelope", value: decodeEnvelope(json) };
}

/** @param {Request} request @param {string} [shown]
 * @returns {Promise<{ answer: Answer, view: string | undefined }>} */
async function answerOf(request, shown) {
  if (exported) {
    // One request at a time, each checked after the one before it settled: a request queued
    // behind a failing one never enters the engine (several can wait on one start-up).
    const run = async () => {
      const e = await engine();
      if (engineDead) throw new EngineError("the engine stopped earlier");
      try {
        /** @type {unknown} */
        const json = JSON.parse(await e.request(JSON.stringify(request)));
        const answer = decodeAnswer(json, request);
        if (answer.kind === "problem" && !recoverable.has(answer.value.kind))
          throw new EngineError("the engine answered a fatal problem");
        return { answer, view: /** @type {string | undefined} */ (undefined) };
      } catch (err) {
        engineDead = true;
        stopEngine();
        throw err;
      }
    };
    const out = engineQueue.then(run, run);
    engineQueue = out.then(
      () => undefined,
      () => undefined,
    );
    return out;
  }
  // Relative: a proxy may serve the page under a path. Without a token, no `Authorization`
  // header, so the browser's own login reaches a proxy that adds the token (`--token-file`).
  const send = (/** @type {string | undefined} */ token) =>
    fetch("api/answer", {
      method: "POST",
      headers: {
        ...(token === undefined ? {} : { Authorization: `Bearer ${token}` }),
        "Content-Type": "application/json",
        ...(shown === undefined ? {} : { "X-Fvtrace-View": shown }),
      },
      body: JSON.stringify(request),
    });
  // Each credential once, in order: the address token, the stored one, none (a login proxy in
  // front adds its own). 403 = fvtrace refused the token; 401 = a login proxy refused the request
  // (fvtrace never answers 401).
  const stored = storedToken();
  const address = offered;
  let res;
  const tokens = new Set([address, stored].filter((t) => t !== undefined));
  for (const token of [...tokens, undefined]) {
    // Each next credential waits on the last one's refusal.
    // oxlint-disable-next-line no-await-in-loop
    res = await send(token);
    if (res.status !== 401 && res.status !== 403) {
      // Kept on an answer fvtrace gives past its access check alone: the envelope or a problem
      // (a refused what-if counts); a proxy's or a router's error proves nothing.
      if (token !== undefined && token === address && [200, 400, 409].includes(res.status)) {
        keepToken(token);
      }
      break;
    }
    if (token !== undefined && token === stored) forgetToken(token);
  }
  // Offered to every request that starts before the first one settles, as before.
  if (offered === address) offered = undefined;
  if (res === undefined) throw new Error("no request was sent");
  /** @type {unknown} */
  const json = await res.json();
  return {
    answer: decodeAnswer(json, request),
    view: res.headers.get("X-Fvtrace-View") ?? undefined,
  };
}

/**
 * One evaluation request (U-coalesce): at most one in flight; a newer one waits behind it and
 * replaces any older waiting one. Undefined = a newer evaluation superseded it.
 * @param {number} n its request number @param {Request} request
 */
async function evaluation(n, request) {
  if (flying) {
    queued?.();
    busy(1);
    try {
      await new Promise((resume) => {
        queued = () => resume(undefined);
      });
    } finally {
      busy(-1);
    }
    if (n !== evaluations) return undefined;
  }
  flying = true;
  try {
    return await ask(request);
  } finally {
    flying = false;
    const next = queued;
    queued = undefined;
    next?.();
  }
}

/** What a failed request to the server says. @param {unknown} e */
const requestFailure = (e) =>
  e instanceof DecodeError
    ? `This page does not understand the server's answer (${e.message}). Update fvtrace.`
    : "The server did not answer. Is fvtrace serve still running?";

/** The server cannot read the claims and facts on record (V-serve: 409): no view to show. */
const recordProblems = new Set(["no-trace", "unreadable", "invalid"]);

/** The page in place of its view when the record cannot be read: its title says so, the server's
 * message gives the fix, and the loading lines, board + tour leave (`.unavailable`). */
function cannotShow(/** @type {string} */ message) {
  endTour();
  outdated = false;
  byId("analysis-title").textContent = "This analysis cannot be shown";
  document.body.classList.add("unavailable");
  showError(message);
}

/** A problem the page's engine may answer without failing (kernel.md E-gui). */
const recoverable = new Set(["what-if", "action", "item"]);

// The newest request wins (`evaluations`): a slower earlier answer, or the engine's start-up,
// never overwrites a later what-if, action, reset or click.
/** Evaluates the shown what-if, or the action `action` from it (kernel.md V-action); an adopted
 * action's what-if reaches the address through `record` (the caller's history policy). The outcome:
 * its view `shown`, the request `refused` (its problem shown), or neither (a failure, a Stop, a
 * newer request's win).
 * @param {string} [action] @param {() => void} [record]
 * @returns {Promise<"shown" | "refused" | "neither">} */
async function load(action, record = () => writeHash()) {
  if (exportDamage !== undefined) {
    showError(exportDamage);
    return "neither";
  }
  if (exported && !action) {
    try {
      // The recorded view paints first, with no engine: alone, or until the answer.
      if (!view.spec || !env) showRecorded(exported);
    } catch (e) {
      showError(e instanceof DecodeError ? `This page is damaged (${e.message}).` : String(e));
      return "neither";
    }
    if (legacyAction !== undefined) {
      // An older export's `#action=X` link: the engine expands X from the recorded view.
      const id = legacyAction;
      legacyAction = undefined;
      await legacy(id);
      return "neither";
    }
    if (!view.spec) {
      evaluations++;
      void loadDetails();
      return "shown";
    }
  }
  const spec = action ? whatifSpec(view.whatif) : view.spec;
  const n = ++evaluations;
  if (action) requested = undefined;
  let answered = false;
  try {
    const got = await evaluation(n, action ? { whatif: spec, action } : { whatif: spec });
    if (!got || n !== evaluations) return "neither";
    answered = true;
    const { answer, view: read } = got;
    const problem = answer.kind === "problem" ? answer.value : undefined;
    if (problem && !exported && recordProblems.has(problem.kind)) {
      cannotShow(problem.message);
      return "refused";
    }
    if (problem) {
      if (problem.kind === "what-if" && spec) await fallBack(problem.message);
      else {
        // A refused action superseded any pending symbol's what-if: the address returns to the
        // view on screen (it held the pending one, which never showed).
        if (action && view.spec !== spec) {
          view.spec = spec;
          writeHash(true);
        }
        showError(problem.message);
      }
      return "refused";
    }
    if (answer.kind !== "envelope") throw new DecodeError("expected an envelope");
    const e = answer.value;
    adopt(e);
    shownView = read;
    view.whatif = new Map(e.overrides.map((o) => [o.fact, o.status]));
    if (action) {
      view.spec = whatifSpec(view.whatif);
      record();
    }
    byId("error").hidden = true;
    document.body.classList.remove("unavailable");
    render();
    void loadDetails();
    return "shown";
  } catch (e) {
    // A fatal answer ends the engine even when a newer request superseded this one.
    if (exported) engineFailure(exported);
    else
      showError(
        answered
          ? `This page cannot show the server's answer (${String(e)}). Reload the page.`
          : requestFailure(e),
      );
    return "neither";
  } finally {
    // The newest request settled: the shown what-if is again the one a click builds on.
    if (n === evaluations) {
      requested = undefined;
      if (outdated) {
        outdated = false;
        void load();
      }
    }
  }
}

/** A what-if that the record refuses: the facts as recorded, then the engine's `message` over them
 * once they show (a fallback that shows no view says why itself). @param {string} message */
async function fallBack(message) {
  view.spec = "";
  requested = new Map();
  writeHash();
  if ((await load()) === "shown")
    showError(`${message}. This page shows the facts as recorded instead.`);
}

/** A details request's problem that concerns the whole view (V-serve), handled as an evaluation's:
 * the record cannot be read, it changed since the shown answer, or it now refuses the shown
 * what-if. False = the problem is the item's own.
 * @param {{ kind: string, message: string }} problem */
async function viewProblem({ kind, message }) {
  if (recordProblems.has(kind)) cannotShow(message);
  else if (kind !== "view" && kind !== "what-if") return false;
  else if (flying) outdated = true;
  else if (kind === "view") await load();
  else await fallBack(message);
  return true;
}

/** An older export's `#action=X`: the engine's expansion of X from the recorded view, or a notice
 * over the recorded view when it suggests no such what-if. */
async function legacy(/** @type {string} */ id) {
  if (engineDead) {
    showError(engineNotice);
    return;
  }
  view.spec = "";
  // The older link's address keeps its other parts; its `action` becomes the what-if, in place (an
  // empty one when X raises nothing). Only a refusal says that the page holds no such what-if: an
  // engine that failed or was stopped has said why.
  const outcome = await load(id, () => {
    const p = new URLSearchParams(location.hash.slice(1));
    p.delete("action");
    p.set("whatif", view.spec);
    history.replaceState(null, "", `#${p.toString()}`);
  });
  if (outcome === "refused") {
    showError(`This page holds no what-if "${id}", so it shows the facts as recorded.`);
    writeHash();
  }
}

/** The excluded pairs a card on screen names (user ruling: lists on request), asked once per card
 * and view: as the card mounts, or for a kept card as the board takes a new view
 * (`renderBoard`); an answer for an older view is dropped. @param {Claim} c */
function askPairs(c) {
  if (c.incompatibleCount === 0 || pairsAsked.has(c.id) || (exported && engineDead)) return;
  pairsAsked.add(c.id);
  const spec = whatifSpec(view.whatif);
  const readView = shownView;
  const asked = generation;
  void (async () => {
    try {
      const { answer, view: read } = await ask(
        { whatif: spec, details: `claim:${c.id}` },
        readView,
      );
      // An answer for an earlier envelope (another view, even with the same what-if) is dropped.
      if (asked !== generation) return;
      if (answer.kind === "problem") await viewProblem(answer.value);
      if (answer.kind !== "details" || !detailsMatch(answer.value, read, readView)) return;
      excludedPairs.set(c.id, answer.value.incompatible ?? []);
      keepFocus(renderBoard);
    } catch {
      // Served: the card keeps its other lines. Exported: the engine failed, for good (E-gui).
      if (exported) engineFailure(exported);
    }
  })();
}

/** @param {import("./envelope.js").Details} answer @param {string | undefined} read
 * @param {string | undefined} expected */
function detailsMatch(answer, read, expected) {
  return read === expected && JSON.stringify(answer.overrides) === JSON.stringify(env?.overrides);
}

/** The selection's details for the shown view (kernel.md V-details); the inspector shows the
 * summary meanwhile. */
async function loadDetails() {
  const sel = view.selection;
  if (!sel || !env) {
    details = undefined;
    return;
  }
  const item = `${sel.kind}:${sel.id}`;
  const readView = shownView;
  const asked = generation;
  if (exported && engineDead) {
    details = { item, state: engineNotice === engineStopped ? "stopped" : "off" };
    keepFocus(renderInspector);
    return;
  }
  details = { item, state: "pending" };
  keepFocus(renderInspector);
  const n = ++detailsAsked;
  try {
    const { answer, view: read } = await ask(
      { whatif: whatifSpec(view.whatif), details: item },
      readView,
    );
    if (n !== detailsAsked || asked !== generation) return;
    if (answer.kind === "problem") {
      if (await viewProblem(answer.value)) return;
      details = { item, state: "problem", message: answer.value.message };
    } else if (answer.kind === "details") {
      if (!detailsMatch(answer.value, read, readView)) return;
      details = { item, state: "ready", value: answer.value };
    }
  } catch (e) {
    // Exported: any failure ends the engine for the session (E-gui), whichever request met it;
    // the reset's own details request finds the engine dead and asks nothing.
    if (exported) {
      engineFailure(exported);
      return;
    }
    if (n !== detailsAsked || asked !== generation) return;
    details = { item, state: "problem", message: requestFailure(e) };
  }
  keepFocus(renderInspector);
}
/** @param {Map<string, string>} w */
function setWhatif(w) {
  if (exported && engineDead && w.size > 0) {
    showError(engineNotice);
    return;
  }
  requested = w;
  view.spec = whatifSpec(w);
  writeHash();
  void load();
}

/** @param {Selection | undefined} sel @param {Selection["kind"]} kind @param {string} id */
const selects = (sel, kind, id) => sel?.kind === kind && sel.id === id;

/**
 * Selects an item for a click + the find route: the address, another question's board when the
 * claim sits there, then `mount` (the find route mounts its row first), the highlight + the details
 * panel (U-select: no card is rebuilt).
 * @param {Selection["kind"]} kind @param {string} id
 * @param {() => HTMLElement | undefined} [mount] @returns {HTMLElement | undefined}
 */
function choose(kind, id, mount = () => undefined) {
  view.selection = { kind, id };
  const q = kind === "claim" ? ix?.claims.get(id)?.question : undefined;
  const changed = q && q !== view.question;
  if (q) view.question = q;
  writeHash();
  if (changed) showQuestion();
  const row = mount();
  drawSelection();
  renderInspector();
  void loadDetails();
  return row;
}

/** @type {import("./panels.js").Handlers} */
const on = {
  select(kind, id) {
    choose(kind, id);
    byId("inspector").focus();
  },
  canToggle(fact) {
    return view.whatif.has(fact) || on.hasAction(`suppose:${fact}`);
  },
  toggle(fact) {
    // A symbol does what its label says (suppose, or restore the recorded status), at the status
    // the engine names, on the newest requested what-if: a pending click's, else the shown one
    // (kernel.md E-gui).
    const w = new Map(requested ?? view.whatif);
    w.delete(fact);
    if (view.whatif.has(fact)) setWhatif(w);
    else {
      const status = on.supposeStatus(fact);
      // The new fact first, as the expansion orders it (the action's keys, then the rest).
      if (status) setWhatif(new Map([[fact, status], ...w]));
    }
  },
  supposeStatus(fact) {
    return on.hasAction(`suppose:${fact}`) ? ix?.facts.get(fact)?.ceiling : undefined;
  },
  pairsOf(claim) {
    return excludedPairs.get(claim);
  },
  hasAction(action) {
    return ix?.actions.has(action) ?? false;
  },
  apply(action) {
    if (exported && engineDead) {
      showError(engineNotice);
      return;
    }
    void load(action);
  },
};

/**
 * The find route's choice: selected like a click, its card or row mounted (U-access: the route
 * reaches rows not mounted), scrolled into view and focused; a fact, which has no row, focuses
 * the inspector. @param {Selection["kind"]} kind @param {string} id
 */
function reveal(kind, id) {
  // The kind filter gives way to the experiment that the reader asked for.
  const hides =
    kind === "experiment" && view.filter !== "all" && ix?.experiments.get(id)?.kind !== view.filter;
  if (hides) view.filter = "all";
  const row = choose(kind, id, () => {
    /** @type {HTMLElement | undefined} */
    let r;
    if (hides) renderExperiments();
    if (kind === "claim") for (const g of boardGroups.values()) r ??= g.list.show(`claim:${id}`);
    else if (kind === "experiment") r = experimentList.show(`experiment:${id}`);
    return r;
  });
  const button = row?.querySelector(".tag-id .ref, .experiment-meta .ref");
  if (row && button instanceof HTMLElement) {
    row.scrollIntoView({ block: "center" });
    button.focus();
  } else byId("inspector").focus();
}

/** Lists the field's matches; they are listed again with each view + question that the page shows,
 * since a match shows a claim's words + names its question where that is another one. */
function find() {
  const input = byIdAs("find", HTMLInputElement);
  const list = byId("find-results");
  const line = byId("find-count");
  if (!env || !ix || !input.value.trim()) {
    list.hidden = true;
    line.hidden = true;
    fill(list);
    return [];
  }
  entries ??= entriesOf(env);
  const found = search(entries, input.value);
  const x = ix;
  const shown = results(
    input.value,
    found,
    (q) => (q === view.question ? undefined : x.questions.get(q)?.title),
    (m) => reveal(m.kind, m.id),
  );
  line.textContent = shown.line;
  line.hidden = false;
  fill(list, shown.rows);
  list.hidden = shown.rows.length === 0;
  return found.matches;
}

/** The selection drawn on the mounted cards + rows (a kept element keeps its marks). */
/** @type {Selection | undefined} */
let drawn;

function drawSelection() {
  mark(drawn, false);
  mark(view.selection, true);
  drawn = view.selection;
}

/** @param {Selection | undefined} sel @param {boolean} selected */
function mark(sel, selected) {
  if (sel?.kind === "claim") {
    for (const g of boardGroups.values()) {
      const n = g.list.node(`claim:${sel.id}`);
      if (n) markCard(n, selected);
    }
  } else if (sel?.kind === "experiment") {
    const n = experimentList.node(`experiment:${sel.id}`);
    if (n) markRow(n, selected);
  }
}

/** Claims of the question in the engine's verdict order, untitled (each card names its verdict);
 * overlooked + new-data apart, titled. */
/** @param {Envelope} e @param {import("./lookups.js").Lookups} x @returns {[string, string, Claim[]][]} */
function groups(e, x) {
  const claims = x.byQuestion.get(view.question) ?? [];
  const mine = ["can", "conditional", "open", "cannot"].flatMap((st) =>
    claims.filter((c) => c.final === st),
  );
  const existing = mine.filter((c) => !x.prospective.has(c.subject));
  /** @type {[string, string, Claim[]][]} */
  const out = [["existing", "", existing.filter((c) => !c.latent)]];
  out.push(["latent", "Overlooked directions", existing.filter((c) => c.latent)]);
  // One pass by subject: a filter per new-data subject cost subjects × claims (prereqs at 26,825:
  // 8,942 subjects, 1.4 s per render).
  /** @type {Map<string, Claim[]>} */
  const bySubject = new Map();
  for (const c of mine) {
    const list = bySubject.get(c.subject);
    if (list) list.push(c);
    else bySubject.set(c.subject, [c]);
  }
  for (const s of e.subjects.filter((y) => x.prospective.has(y.id))) {
    out.push([`subject:${s.id}`, `On new data: ${s.title}`, bySubject.get(s.id) ?? []]);
  }
  return out.filter(([, , cs]) => cs.length > 0);
}

function renderScenario(
  /** @type {Envelope} */ e,
  /** @type {import("./lookups.js").Lookups} */ x,
) {
  const bar = byId("scenario");
  bar.classList.toggle("hypothetical", e.mode === "what-if");
  fill(
    byId("scenario-text"),
    e.mode === "what-if"
      ? [
          h("strong", { class: "what-if-lead" }, "Showing a what-if: "),
          "suppose ",
          e.overrides
            .filter((o) => x.facts.has(o.fact))
            .map((o) => `${o.fact} ${word(supposedAs, o.status)}`)
            .join(", "),
          ". Nothing has been recorded.",
        ]
      : [
          h("strong", { class: "scenario-head" }, "Showing the facts as recorded."),
          " Press a fact's symbol to see what would change if it were verified.",
        ],
  );
  byId("reset").hidden = e.mode !== "what-if";
  // The review state, once for the page: it qualifies every verdict alike.
  const who = e.review.reviewer ?? "A reviewer";
  const when = e.review.date ?? "a recorded date";
  fill(
    byId("review"),
    e.review.state === "reviewed"
      ? `Reviewed by ${who} on ${when}.`
      : e.review.state === "stale"
        ? [
            h("strong", {}, "Changed since the last review."),
            ` ${who} reviewed the claims and facts on ${when}. Check the changes before you rely on the verdicts.`,
          ]
        : h("strong", {}, "Not reviewed yet."),
  );
  // Replay notices are recorded: the same line in every mode.
  const replays = byId("replays");
  replays.hidden = e.notices.length === 0;
  fill(replays, e.notices.length ? noticeLine(e.notices, x, on) : []);
}

/**
 * Runs `redraw`, then gives a control that it moved (taken out + put back, which drops the
 * focus) its focus again, and hands the focus of one that it replaced to the control's successor (U-access: focus stays on its item): the same key in the same part of the page, its row
 * mounted first when a long list no longer shows it; without a successor, the details panel keeps
 * the reader's place. The page scrolls to the focus only where it was in view.
 * @param {() => void} redraw
 */
function keepFocus(redraw) {
  const el = document.activeElement;
  const key = el instanceof HTMLElement ? el.dataset["key"] : undefined;
  const region = el?.closest("[id]");
  if (!el || key === undefined || !(region instanceof HTMLElement)) return redraw();
  const { top, bottom } = el.getBoundingClientRect();
  const preventScroll = bottom <= 0 || top >= innerHeight;
  // An id can stand more than once in one part (the details name a fact in several lists).
  const nth = keyed(region, key).indexOf(el);
  redraw();
  if (el === document.activeElement) return;
  if (!keyed(region, key).length) mountKeyed(region, key);
  const next = keyed(region, key);
  const heir = el.isConnected ? el : (next[nth] ?? next[0]);
  if (heir instanceof HTMLElement) heir.focus({ preventScroll });
  else if (region.id === "inspector") region.focus({ preventScroll: true });
}

/** The controls `key` in `region`. @param {HTMLElement} region @param {string} key */
function keyed(region, key) {
  return [...region.querySelectorAll(`[data-key="${CSS.escape(key)}"]`)];
}

/** Mounts the rows of `region`'s long lists that hold the control `key`: a card's own lists, or
 * any list that names its rows by their item (`refs`, …). @param {HTMLElement} region
 * @param {string} key */
function mountKeyed(region, key) {
  const [, part, owner = "", id = ""] = /^(switch|label|cond|ref):([^:]+):(.+)$/.exec(key) ?? [];
  if (!part) return;
  const lists =
    part === "ref"
      ? region.querySelectorAll('ul, [role="list"]')
      : boardNode(`claim:${owner}`)?.querySelectorAll(
          part === "cond" ? ".conditions-list" : ".contacts",
        );
  for (const list of lists ?? []) showIn(list, id);
}

/** @param {string} key */
function boardNode(key) {
  for (const g of boardGroups.values()) {
    const n = g.list.node(key);
    if (n) return n;
  }
  return undefined;
}

/** The question + layout the board's groups show. */
let boardShows = "";
/** The board's groups by layout + identity: each a section with its own feed (U-long). */
/** @type {Map<string, { section: HTMLElement, head: string, list: LazyList }>} */
const boardGroups = new Map();
/** @param {string} id @param {[string, string]} noun */
const rowList = (id, noun) => new LazyList(byId(id), { posinset: true, sentinel: "li", noun });
const experimentList = rowList("experiment-list", ["experiment", "experiments"]);
const workList = rowList("work-list", ["fact", "facts"]);
const blockerList = rowList("blocker-list", ["fact", "facts"]);
const checkList = rowList("check-list", ["check", "checks"]);
/** The first board drawn: `tools/scale-gui.mjs` times the first view to the frame after it. */
let boardShown = false;

function render() {
  if (!env || !ix || document.body.classList.contains("unavailable")) return;
  const [e, x] = [env, ix];
  keepFocus(() => draw(e, x));
  if (!boardShown) {
    boardShown = true;
    performance.mark("fvtrace:board");
    // A frame's callbacks run before its paint: the next frame's come after it.
    requestAnimationFrame(() => {
      requestAnimationFrame(() => performance.mark("fvtrace:painted"));
    });
  }
}

/** Every part of the page for the shown envelope. @param {Envelope} e
 * @param {import("./lookups.js").Lookups} x */
function draw(e, x) {
  if (!e.questions.some((q) => q.id === view.question)) view.question = e.questions[0]?.id ?? "";
  byId("analysis-title").textContent = e.analysis.title;
  byId("analysis-summary").textContent = e.analysis.summary;
  renderScenario(e, x);
  fill(byId("how-key"), factKey(e.counts));
  renderQuestions(e, x);
  showQuestion();
  renderInspector();
  renderExperiments();
  renderWork();
  blockerList.set(
    e.blockers.map((b) => ({
      key: `blocker:${b.fact}`,
      sig: () => JSON.stringify([b, x.facts.get(b.fact)?.text]),
      make: () => blockerRow(b, x, on),
    })),
  );
  byId("blockers").hidden = e.blockers.length === 0;
  byId("blocker-count").textContent = count(e.blockers.length, "fact", "facts");
  const checks = e.lints.filter((l) => l.waived === undefined);
  checkList.set(
    checks.map((l, i) => ({
      key: `check:${i}`,
      sig: () => JSON.stringify(l),
      make: () => checkRow(l, on),
    })),
  );
  byId("checks").hidden = checks.length === 0;
  byId("check-count").textContent = count(checks.length, "check", "checks");
}

/** What the question bar was made from: a what-if changes none of it, so the tabs stay (U-update). */
let tabsShow = "";

/** The question bar + the phones' picker, a tab per question; `showQuestion` marks the open one.
 * @param {Envelope} e @param {import("./lookups.js").Lookups} x */
function renderQuestions(e, x) {
  const tabs = e.questions.map((q) => ({ ...q, claims: x.byQuestion.get(q.id)?.length ?? 0 }));
  const shows = JSON.stringify(tabs);
  if (shows === tabsShow) return;
  tabsShow = shows;
  fill(
    byId("questions"),
    tabs.map((q) =>
      h(
        "button",
        {
          class: "question-tab",
          "data-key": `question:${q.id}`,
          type: "button",
          onclick: () => openQuestion(q.id),
        },
        q.title,
        h("small", { class: "question-count" }, count(q.claims, "claim", "claims")),
      ),
    ),
  );
  fill(
    byIdAs("question-select", HTMLSelectElement),
    tabs.map((q) => h("option", { value: q.id }, q.title)),
  );
}

/** @param {string} id */
function openQuestion(id) {
  view.question = id;
  writeHash();
  showQuestion();
}

/** The question `view.question`: its tab marked, its text over its board, and the find route's
 * matches, which name every other question. */
function showQuestion() {
  const tabs = byId("questions");
  tabs.querySelector('[aria-current="true"]')?.removeAttribute("aria-current");
  keyed(tabs, `question:${view.question}`)[0]?.setAttribute("aria-current", "true");
  byIdAs("question-select", HTMLSelectElement).value = view.question;
  byId("question-title").textContent = ix?.questions.get(view.question)?.text ?? "";
  renderBoard();
  find();
}

/**
 * The board for the shown question + layout: one section per group, each a feed whose cards keep
 * their elements while their inputs stay the same (U-update); the selected card is mounted first
 * on the first board.
 */
function renderBoard() {
  if (!env || !ix) return;
  const x = ix;
  for (const b of document.querySelectorAll("[data-layout]"))
    b.setAttribute("aria-pressed", String(b.getAttribute("data-layout") === view.layout));
  const gs = groups(env, x);
  // Another question or layout: other rows, so the lists start at their tops.
  const shows = `${view.layout}|${view.question}`;
  if (shows !== boardShows) {
    boardGroups.clear();
    boardShows = shows;
  }
  const focused =
    document.activeElement instanceof Element
      ? document.activeElement.closest(".circuit, .text-row")?.getAttribute("data-row")
      : undefined;
  const keep =
    focused ?? (view.selection?.kind === "claim" ? `claim:${view.selection.id}` : undefined);
  /** @type {[string, string, Row[]][]} */
  const parts = gs.map(([key, title, cs]) => [
    key,
    title,
    cs.map((c) => ({
      key: `claim:${c.id}`,
      sig: () => claimSig(c, x, on),
      make: () => {
        askPairs(c);
        const row = view.layout === "text" ? textRow(c, x, on) : circuit(c, x, on);
        markCard(row, selects(view.selection, "claim", c.id));
        return row;
      },
    })),
  ]);
  if (view.layout === "text") {
    // Each open fact once, under the claims: what the text view asks to verify.
    const open = [
      ...new Set(gs.flatMap(([, , cs]) => cs.flatMap((c) => c.gaps.concat(c.premises)))),
    ];
    if (open.length)
      parts.push([
        "facts",
        "Facts to verify",
        open.map((id) => ({
          key: `fact:${id}`,
          sig: () => openFactSig(id, x),
          make: () => openFactRow(id, x, on),
        })),
      ]);
  }
  /** @type {HTMLElement[]} */
  const sections = [];
  const seen = new Set();
  for (const [key, title, rows] of parts) {
    const name = `${view.layout}|${key}`;
    const head = `${title}|${rows.length}`;
    seen.add(name);
    let g = boardGroups.get(name);
    if (!g) {
      const feed =
        view.layout === "text"
          ? h("ul", { class: "text-list", "aria-label": title || "Claims" })
          : h("div", { role: "feed", "aria-label": title || "Claims" });
      const section = h("section", { class: "group" }, feed);
      const list = new LazyList(feed, {
        posinset: true,
        sentinel: view.layout === "text" ? "li" : "div",
        noun: title === "Facts to verify" ? ["fact", "facts"] : ["claim", "claims"],
      });
      g = { section, head: "", list };
      boardGroups.set(name, g);
    }
    if (g.head !== head) {
      const n = Number(head.slice(head.lastIndexOf("|") + 1));
      g.section.querySelector(".group-title, .list-count")?.remove();
      // A titled group names its count in its title; the untitled one in a count line (user
      // ruling: every long list shows its size, besides its end line).
      g.section.prepend(
        groupTitle(title, n) ?? h("p", { class: "list-count" }, count(n, "claim", "claims")),
      );
      g.head = head;
    }
    g.list.set(rows, keep === undefined ? {} : { keep });
    sections.push(g.section);
  }
  for (const name of boardGroups.keys()) if (!seen.has(name)) boardGroups.delete(name);
  const board = byId("board");
  if (sections.length !== board.children.length || sections.some((s, i) => board.children[i] !== s))
    fill(board, sections);
  // A card kept from the last view is not made again: its pairs are asked for here.
  for (const g of boardGroups.values())
    for (const key of g.list.mounted.keys()) {
      const c = key.startsWith("claim:") ? x.claims.get(key.slice("claim:".length)) : undefined;
      if (c) askPairs(c);
    }
  // A linked selection past the first rows renders first, in view (U-long).
  const sel = view.selection;
  if (!boardShown && sel?.kind === "claim")
    for (const g of boardGroups.values()) g.list.show(`claim:${sel.id}`)?.scrollIntoView();
  drawSelection();
}

function renderInspector() {
  if (!ix) return;
  const sel = view.selection;
  const shown = details && sel && details.item === `${sel.kind}:${sel.id}` ? details : undefined;
  fill(byId("inspector"), inspector(ix, sel, on, shown));
  // The details' state (pending | ready | problem | off | none): `tools/scale-gui.mjs` times
  // details until "ready", since a failed request also leaves the inspector idle.
  byId("inspector").dataset["details"] = shown?.state ?? "none";
  // `aria-busy` takes "true" (an empty value reads as false).
  if (shown?.state === "pending") byId("inspector").setAttribute("aria-busy", "true");
  else byId("inspector").removeAttribute("aria-busy");
}

function renderExperiments() {
  if (!env) return;
  for (const b of document.querySelectorAll("[data-filter]")) {
    b.setAttribute("aria-pressed", String(b.getAttribute("data-filter") === view.filter));
  }
  const shown = env.experiments.filter((e) => view.filter === "all" || e.kind === view.filter);
  byId("experiment-count").textContent = count(shown.length, "experiment", "experiments");
  const sel = view.selection;
  experimentList.set(
    shown.length
      ? shown.map((e) => ({
          key: `experiment:${e.id}`,
          sig: () => JSON.stringify(e),
          make: () => {
            const row = experimentRow(e, on);
            markRow(row, selects(view.selection, "experiment", e.id));
            return row;
          },
        }))
      : [{ key: "none", sig: () => "", make: noExperiments }],
    sel?.kind === "experiment" ? { keep: `experiment:${sel.id}` } : {},
  );
  drawSelection();
}

function renderWork() {
  if (!env || !ix) return;
  const x = ix;
  // A count shows only above 0; a zero row keeps the column when another row has a count.
  const counted = env.work.some((w) => w.unlocks.length > 0);
  byId("work-count").textContent = count(env.work.length, "fact", "facts");
  workList.set(
    env.work.length
      ? env.work.map((w) => ({
          key: `work:${w.fact}`,
          sig: () => workSig(w, x, counted),
          make: () => workRow(w, x, on, counted),
        }))
      : [{ key: "none", sig: () => "", make: noWork }],
  );
}

function wire() {
  byId("stop").addEventListener("click", () => {
    engineNotice = engineStopped;
    haltEngine();
  });
  const findInput = byIdAs("find", HTMLInputElement);
  findInput.addEventListener("input", () => void find());
  findInput.addEventListener("keydown", (ev) => {
    if (ev.key === "Enter") {
      // Focus moves to the match: the key's own activation must not press the button it lands on.
      ev.preventDefault();
      const [first] = find();
      if (first) reveal(first.kind, first.id);
    } else if (ev.key === "Escape") {
      findInput.value = "";
      find();
    }
  });
  byId("reset").addEventListener("click", () => setWhatif(new Map()));
  byId("export-note").hidden = !exported;
  byId("question-select").addEventListener("change", (ev) => {
    if (ev.target instanceof HTMLSelectElement) openQuestion(ev.target.value);
  });
  for (const b of document.querySelectorAll("[data-layout]")) {
    b.addEventListener("click", () => {
      view.layout = b.getAttribute("data-layout") === "text" ? "text" : "circuits";
      writeHash();
      renderBoard();
    });
  }
  for (const b of document.querySelectorAll("[data-filter]")) {
    b.addEventListener("click", () => {
      const f = b.getAttribute("data-filter");
      view.filter = f === "dry" || f === "wet" ? f : "all";
      writeHash();
      renderExperiments();
    });
  }
  window.addEventListener("popstate", () => {
    const before = view.spec;
    const selected = view.selection;
    readHash();
    if (
      view.spec === before &&
      legacyAction === undefined &&
      !document.body.classList.contains("unavailable")
    ) {
      render();
      if (`${selected?.kind}:${selected?.id}` !== `${view.selection?.kind}:${view.selection?.id}`)
        void loadDetails();
    } else void load();
  });
}

/** @type {[string, State][]} */
const pairs = [
  ["proved", "can"],
  ["assumed", "conditional"],
  ["open", "open"],
  ["violated", "cannot"],
];

/** @type {Record<string, string>} */
const factMeanings = {
  proved: "Proved, or accepted by a proved checker",
  assumed: "Taken as true: the claim holds only if it is",
  open: "Neither verified nor assumed yet",
  violated: "Shown to be false",
};

/** @param {string} st */
const factCell = (st) => [
  h("span", { class: `switch ${st}`, "aria-hidden": "true" }, switchSvg(st)),
  h(
    "span",
    { class: "key-text" },
    h("span", {}, st === "proved" ? "Verified" : word(statuses, st)),
    h("small", {}, word(factMeanings, st)),
  ),
];

/** @param {Record<State, number>} counts @param {State} st */
const verdictCell = (counts, st) => [
  lamp(st),
  h("b", { class: "stat-count" }, counts[st].toLocaleString("en-US")),
  h(
    "span",
    { class: "key-text" },
    h("span", {}, word(verdicts, st)),
    h("small", { class: "verdict-meaning" }, word(verdictMeanings, st)),
  ),
];

/** The key: each kind of fact beside the verdict it gives as a claim's weakest + its count. */
/** @param {Record<State, number>} counts */
const factKey = (counts) =>
  h(
    "table",
    { class: "key-pairs" },
    h(
      "thead",
      {},
      h(
        "tr",
        {},
        h("th", { scope: "col", colspan: "2" }, "Facts"),
        h("th", { scope: "col", colspan: "3" }, "Claims"),
      ),
    ),
    h(
      "tbody",
      {},
      pairs.map(([sw, st]) =>
        h(
          "tr",
          {},
          factCell(sw).map((c) => h("td", {}, c)),
          verdictCell(counts, st).map((c) => h("td", {}, c)),
        ),
      ),
    ),
  );

/** Mounts a symbol that the reader can press, for the tour's what-if step, when none is mounted: a
 * long diagram's first rows can all be inert. */
function mountSymbol() {
  if (!env || !ix || view.layout === "text" || document.querySelector(pressable)) return;
  for (const [, , claims] of groups(env, ix))
    for (const c of claims) {
      const fact = drawnFacts(c).find((id) => on.canToggle(id));
      if (fact === undefined) continue;
      for (const g of boardGroups.values()) g.list.show(`claim:${c.id}`);
      mountKeyed(byId("board"), `switch:${c.id}:${fact}`);
      return;
    }
}

for (const id of ["tour-start", "tour-start-how"]) {
  const b = byId(id);
  b.addEventListener("click", () => {
    mountSymbol();
    startTour(b);
  });
}

// Start last: an exported page renders during this module's evaluation, so everything `render`
// reads (the key table, the lists above) must already be initialized.
if (!exported) takeToken();
readHash();
wire();
void load();
