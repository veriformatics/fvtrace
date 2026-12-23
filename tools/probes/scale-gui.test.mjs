import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";
import { chromium } from "@playwright/test";
import { exportedPage } from "../../tests/engine/cases.mjs";

const source = readFileSync("tools/scale-gui.mjs", "utf8");
const start = source.indexOf("async function timed(");
const end = source.indexOf("\n}\n", source.indexOf("async function first(", start)) + 3;
/** @typedef {(p: import('@playwright/test').Page,
 * waits: ({kind: 'ready', id: string} | {kind: 'busy'} | {kind: 'answered'})[],
 * click: () => Promise<void>) => Promise<(number | undefined)[]>} Timer */
/** @typedef {(p: import('@playwright/test').Page, url: string) => Promise<number | undefined>} First */
/** @param {unknown} value @returns {value is Timer & First} */
function isTimer(value) {
  return typeof value === "function";
}
// Load the exact helper without starting the CLI's browser + server.
const loaded = /** @type {unknown} */ (
  await import(
    `data:text/javascript,${encodeURIComponent(`const patience = 5000; ${source.slice(start, end)}export { timed, first };`)}`
  )
);
assert.ok(
  loaded !== null &&
    typeof loaded === "object" &&
    "timed" in loaded &&
    isTimer(loaded.timed) &&
    "first" in loaded &&
    isTimer(loaded.first),
);
const { timed, first } = loaded;

/** Opens the synthetic study's exported page, `plant` run in it first.
 * @param {() => void} plant
 * @param {(p: import("@playwright/test").Page, url: string) => Promise<void>} check */
async function onPage(plant, check) {
  const dir = mkdtempSync(join(tmpdir(), "scale-gui-page-"));
  const browser = await chromium.launch();
  try {
    writeFileSync(join(dir, "page.html"), exportedPage());
    const p = await browser.newPage();
    await p.addInitScript(plant);
    await check(p, pathToFileURL(join(dir, "page.html")).href);
  } finally {
    await browser.close();
    rmSync(dir, { recursive: true, force: true });
  }
}

void test("a what-if that the engine fails has a busy time and no answer time", async () => {
  await onPage(
    () => {
      // Once the page carries the mark, the worker reports a failure in place of each answer.
      const send = Reflect.get(Worker.prototype, "postMessage");
      Worker.prototype.postMessage = function (/** @type {{ id: number, op: string }} */ msg) {
        if (msg.op !== "request" || document.body.dataset["plant"] === undefined) {
          Reflect.apply(send, this, [msg]);
          return;
        }
        setTimeout(() => {
          this.dispatchEvent(
            new MessageEvent("message", { data: { id: msg.id, failed: "planted" } }),
          );
        }, 250);
      };
    },
    async (p, url) => {
      // Two supposed facts: restoring the only one shows the recorded facts without the engine.
      await p.goto(`${url}#whatif=O2=checked,EN2=proved`);
      await p.waitForSelector("#scenario.hypothetical");
      await p.evaluate(() => {
        document.body.dataset["plant"] = "";
      });
      const [busy, answered] = await timed(p, [{ kind: "busy" }, { kind: "answered" }], () =>
        p.locator('article.circuit button.switch:not([aria-disabled="true"])').first().click(),
      );
      assert.ok(busy !== undefined, "no busy state");
      assert.equal(answered, undefined, await p.locator("#error").innerText());
    },
  );
});

void test("the first view ends after the frame that painted the board", async () => {
  await onPage(
    () => {
      // The first frame after the board exists keeps its callbacks busy for 250 ms.
      const frame = requestAnimationFrame.bind(window);
      window.requestAnimationFrame = (f) =>
        frame((t) => {
          f(t);
          if (
            document.body.dataset["frameEnd"] === undefined &&
            performance.getEntriesByName("fvtrace:board").length > 0
          ) {
            const until = performance.now() + 250;
            while (performance.now() < until);
            document.body.dataset["frameEnd"] = String(performance.now());
          }
        });
    },
    async (p, url) => {
      const ms = await first(p, url);
      const frameEnd = await p.evaluate(() => Number(document.body.dataset["frameEnd"]));
      assert.ok(frameEnd > 250, "the plant never ran");
      assert.ok(
        ms !== undefined && ms >= frameEnd,
        `reported ${ms} ms, the frame's callbacks end at ${frameEnd}`,
      );
    },
  );
});

void test("details timing waits for the same item's new answer", async () => {
  const browser = await chromium.launch();
  try {
    const p = await browser.newPage();
    await p.setContent(
      '<button id="again">C0</button><div id="inspector" data-details="ready"><div class="claim-tag"><span class="tag-id">C0</span></div></div>',
    );
    await p.evaluate(() => {
      const again = document.querySelector("#again");
      if (!again) throw new Error("missing click fixture");
      again.addEventListener("click", (ev) => {
        const inspector = document.querySelector("#inspector");
        if (!inspector) throw new Error("missing details fixture");
        inspector.setAttribute("data-details", "pending");
        setTimeout(() => {
          inspector.setAttribute("data-details", "ready");
          document.body.dataset.actualMs = String(performance.now() - ev.timeStamp);
        }, 1200);
      });
    });
    const [reported] = await timed(p, [{ kind: "ready", id: "C0" }], () =>
      p.locator("#again").click(),
    );
    assert.ok(
      reported !== undefined && reported >= 1000,
      `pre-click details were timed as ${reported} ms`,
    );
    assert.ok((await p.evaluate(() => Number(document.body.dataset.actualMs))) >= 1000);
  } finally {
    await browser.close();
  }
});
