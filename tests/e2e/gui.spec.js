import { test, expect } from "@playwright/test";
import { AxeBuilder } from "@axe-core/playwright";
import { appendFile, mkdir, readFile, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { fvtrace, isRecord, serveFvtrace, serveScale } from "./fvtrace-server.js";
import { card, verdict } from "./selectors.js";

const root = fileURLToPath(new URL("../../", import.meta.url));

/** @type {Awaited<ReturnType<typeof serveFvtrace>>} */
let web;
test.afterEach(async () => {
  await web.close();
});

/**
 * Presses `key` `n` times, one press after another (each waits for the page to take the last).
 * @param {import("@playwright/test").Page} page @param {string} key @param {number} n
 * @returns {Promise<void>}
 */
async function pressTimes(page, key, n) {
  if (n <= 0) return;
  await page.keyboard.press(key);
  await pressTimes(page, key, n - 1);
}

/**
 * Walks the tour from its current step to the end; returns each step whose card overlaps the
 * spotlight (steps without a target spotlight nothing) or, on a phone, leaves the bottom edge.
 * @param {import("@playwright/test").Page} page @param {string[]} [found]
 * @returns {Promise<string[]>}
 */
async function overlapsFrom(page, found = []) {
  const step = await page.evaluate(() => {
    const spot = document.querySelector(".tour-spot");
    const s = spot instanceof HTMLElement && !spot.hidden ? spot.getBoundingClientRect() : null;
    const c = document.querySelector(".tour-card")?.getBoundingClientRect();
    const below = c ? innerHeight - c.bottom : -1;
    return {
      count: document.querySelector(".tour-count")?.textContent ?? "",
      title: document.querySelector("#tour-title")?.textContent ?? "",
      spot: s ? { top: s.top, left: s.left, bottom: s.bottom, right: s.right } : null,
      card: c ? { top: c.top, left: c.left, bottom: c.bottom, right: c.right } : null,
      docked: innerWidth > 760 || (below >= 0 && below < 16),
    };
  });
  const { spot, card: c } = step;
  if (!step.docked) found.push(`${step.title}: card not docked, ${JSON.stringify(c)}`);
  if (
    spot &&
    c &&
    spot.top < c.bottom &&
    c.top < spot.bottom &&
    spot.left < c.right &&
    c.left < spot.right
  )
    found.push(`${step.title}: card ${JSON.stringify(c)} over spot ${JSON.stringify(spot)}`);
  const [at, total] = (/(\d+) of (\d+)/.exec(step.count) ?? []).slice(1).map(Number);
  if (at === undefined || total === undefined || at >= total) return found;
  await page.keyboard.press("ArrowRight");
  await expect(page.locator(".tour-count")).toHaveText(`${at + 1} of ${total}`);
  return overlapsFrom(page, found);
}

/**
 * The tour at each size in turn (desktop + phone width): no card covers the part of the page its
 * step explains, and a phone's cards all dock at the bottom.
 * @param {import("@playwright/test").Page} page @param {string} url
 * @param {{ width: number, height: number }[]} [sizes] @param {string[]} [found]
 * @returns {Promise<void>}
 */
async function expectTourClear(
  page,
  url,
  sizes = [
    { width: 1280, height: 720 },
    { width: 390, height: 844 },
  ],
  found = [],
) {
  const [size, ...rest] = sizes;
  if (!size) {
    expect(found).toEqual([]);
    return;
  }
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.setViewportSize(size);
  await page.goto(url);
  await page.locator("article.circuit").first().waitFor();
  await page.locator("#tour-start").click();
  await expect(page.locator(".tour-count")).toHaveText(/^1 of /);
  found.push(...(await overlapsFrom(page)).map((f) => `${size.width}px ${f}`));
  await page.keyboard.press("Escape");
  return expectTourClear(page, url, rest, found);
}

/** A color that shows: a computed one reads `rgb(…)`, or `rgba(…, A)` where it lets the page through.
 * @param {string | false} css */
const painted = (css) => css !== false && !/rgba\([^)]*, 0(\.[0-4]\d*)?\)/.test(css);

/** Tabs `n` times; names each focused control that shows no focus ring (a painted outline of 2px+
 * or a painted shadow under `:focus-visible`). @param {import("@playwright/test").Page} page @param {number} n
 * @param {{ bare: string[], seen: Set<string> }} [acc] */
async function focusRings(page, n, acc = { bare: [], seen: new Set() }) {
  if (n === 0) return acc;
  await page.keyboard.press("Tab");
  const focus = await page.evaluate(() => {
    const el = document.activeElement;
    if (!el || el === document.body) return null;
    const { outlineStyle, outlineWidth, outlineColor, boxShadow } = getComputedStyle(el);
    const label = el.getAttribute("aria-label") ?? el.textContent ?? "";
    return {
      name: `${el.tagName.toLowerCase()} "${label.trim().slice(0, 30)}"`,
      visible: el.matches(":focus-visible"),
      outline: outlineStyle !== "none" && Number.parseFloat(outlineWidth) >= 2 && outlineColor,
      boxShadow: boxShadow !== "none" && boxShadow,
    };
  });
  if (focus) {
    acc.seen.add(focus.name);
    if (!focus.visible || !(painted(focus.outline) || painted(focus.boxShadow)))
      acc.bare.push(focus.name);
  }
  return focusRings(page, n - 1, acc);
}

/** Mounts every row of the page's lists: brings the first end with rows beyond it into view, again
 * and again (a list mounts more as its end comes near; an end jumped past stays as it is).
 * @param {import("@playwright/test").Page} page */
const mountAll = (page) =>
  expect
    .poll(
      () =>
        page.evaluate(() => {
          const ends = [...document.querySelectorAll(".lazy-end:not([hidden])")].filter(
            (end) => end.getClientRects().length > 0,
          );
          ends[0]?.scrollIntoView({ block: "center", behavior: "instant" });
          return ends.length;
        }),
      { timeout: 60_000 },
    )
    .toBe(0);

/** How far the page reaches past the viewport's right edge (CSS px; ≤ 0 = it fits).
 * @param {import("@playwright/test").Page} page */
const sideways = (page) =>
  page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);

const c2Exact =
  "If the treatment did nothing, a difference this large would arise by chance in fewer than 1 " +
  "in 20 random assignments.";

test.describe("the synthetic study", () => {
  test.beforeEach(async () => {
    web = await serveFvtrace();
  });

  test("the recorded view shows the engine's verdicts, headlines and reasons", async ({ page }) => {
    await page.goto(web.url);
    await expect(page.getByRole("heading", { level: 1 })).toHaveText("Synthetic study");
    await expect(page.locator("#review")).toHaveText("Not reviewed yet.");
    await expect(page.locator("#scenario-text")).toHaveText(
      "Showing the facts as recorded. Press a fact's symbol to see what would change if it were verified.",
    );
    const key = page.locator(".key-pairs");
    await expect(key.locator("tbody tr")).toHaveCount(4);
    await expect(key.locator("tbody tr").nth(1)).toContainText("Assumed");
    await expect(key.locator("tbody tr").nth(1)).toContainText("1Conditional");
    await expect(key.locator("tbody tr").nth(2)).toContainText("1Pending verification");
    // The question bar shows for one question too (user ruling).
    await expect(page.locator("#questions")).toContainText("Effect3 claims");
    const c1 = card(page, "C1");
    await expect(c1.locator(".tag-kind")).toHaveText("Measurement");
    await expect(verdict(c1)).toHaveText("Conditional");
    await expect(c1.locator(".sentence")).toHaveText(
      "The difference between treated and control samples measures the average effect of the treatment.",
    );
    await expect(c1.locator(".conditions-label")).toHaveText(["Holds only if"]);
    await expect(c1.locator(".conditions")).toContainText(
      "Why it is needed: Otherwise another difference between the groups could explain the result.",
    );
    await c1.getByText("Show the exact statement").click();
    await expect(c1.locator("details.exact p")).toHaveText(
      "On average over all fair random assignments, the difference between treated and control samples equals the treatment's average effect on these samples.",
    );
    const c2 = card(page, "C2");
    await expect(verdict(c2)).toHaveText("Pending verification");
    await expect(c2.locator(".conditions-label")).toHaveText(["Still open", "Also assumes"]);
    // A restating claim has no reasoning fact in its diagram.
    const c3 = card(page, "C3");
    await expect(c3.locator(".tag-qualifier")).toHaveText("if Collect a new cohort runs");
    await expect(c3.locator(".contact")).toHaveCount(1);
    await expect(c3.locator(".contact")).toContainText("M1");
  });

  test("a fact's symbol supposes it; the engine answers; the address keeps it", async ({
    page,
  }) => {
    await page.goto(web.url);
    const c2 = card(page, "C2");
    await c2.getByRole("button", { name: "Suppose O2 checked" }).click();
    await expect(page.locator("#scenario-text")).toHaveText(
      "Showing a what-if: suppose O2 is verified by a checker. Nothing has been recorded.",
    );
    await expect(verdict(c2)).toHaveText("Pending verification");
    await expect(c2.locator(".tag-qualifier")).toHaveText("what-if");
    await c2.getByRole("button", { name: "Suppose O3 checked" }).click();
    await c2.getByRole("button", { name: "Suppose EN2 proved" }).click();
    await expect(verdict(c2)).toHaveText("Conditional");
    expect(new URL(page.url()).hash).toContain("whatif=");
    await page.reload();
    await expect(verdict(card(page, "C2"))).toHaveText("Conditional");
    await card(page, "C2")
      .getByRole("button", { name: "Restore the recorded status of O2" })
      .click();
    await expect(verdict(card(page, "C2"))).toHaveText("Pending verification");
    await page.getByRole("button", { name: "Show the facts as recorded" }).click();
    await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
    await expect(card(page, "C2").locator(".tag-qualifier")).toHaveCount(0);
  });

  test("a linked what-if goes to the engine as written", async ({ page }) => {
    await page.goto(`${web.url}&whatif=O2%3Dchecked%2CO2%3Dviolated`);
    await expect(page.locator("#error")).toHaveText(
      "O2 appears twice in the what-if. This page shows the facts as recorded instead.",
    );
    await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
    expect(new URL(page.url()).hash).not.toContain("whatif=");
    await page.goto("about:blank");
    await page.goto(`${web.url}&whatif=O2%3Dassumed`);
    await expect(page.locator("#error")).toHaveText(
      "O2 cannot be assumed: facts of its kind must be verified. This page shows the facts as recorded instead.",
    );
    // A stale link: its fact is no longer on record.
    await page.goto("about:blank");
    await page.goto(`${web.url}&whatif=O9%3Dchecked`);
    await expect(page.locator("#error")).toHaveText(
      '"O9" is not a fact on record. This page shows the facts as recorded instead.',
    );
  });

  test("details follow the evidence: a file changed after the page loaded shows the claims again", async ({
    page,
  }) => {
    await page.goto(web.url);
    const inspector = page.locator("#inspector");
    await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
    // kernel.md V-serve: the details request names the shown view; the server answers 409.
    await appendFile(join(web.project, "proofs", "Contrast.lean"), "-- edited\n");
    await card(page, "C1").locator(".contact-label").filter({ hasText: "O1" }).click();
    await expect(inspector).toContainText("Changed since it was pinned");
    await writeFile(
      join(web.project, "proofs", "Contrast.lean"),
      await readFile(join(root, "examples", "synthetic", "project", "proofs", "Contrast.lean")),
    );
  });

  test("details: a fact, a claim with its waived check + plan, an experiment", async ({ page }) => {
    await page.goto(web.url);
    const inspector = page.locator("#inspector");
    await card(page, "C2").locator(".contact-label").filter({ hasText: "O2" }).click();
    await expect(inspector.getByRole("heading", { level: 2 })).toHaveText(
      "Treated samples have a higher average marker level, and chance alone rarely gives a difference this large.",
    );
    await expect(inspector).toContainText(
      "Why it is needed: The claim says chance rarely gives this difference, so the data must show it.",
    );
    await expect(inspector).toContainText("Proved checker on the actual data");
    await card(page, "C2").locator(".tag-id").getByRole("button").click();
    await expect(inspector.getByRole("heading", { level: 2 })).toHaveText(
      "Treated samples show a rise that chance alone rarely produces.",
    );
    await expect(inspector).toContainText(`Exact statement: ${c2Exact}`);
    // A waived check sits in its claim's details, not under "What may be missing" (user ruling).
    await expect(inspector).toContainText(
      "Not needed: a statistics fact. Reason: The test counts every possible split of the samples, so it needs no statistical model.",
    );
    await expect(page.locator("#checks")).toBeHidden();
    await expect(inspector).toContainText(
      "Run E1, E4. If the plan succeeds, the claim reads Conditional.",
    );
    await inspector.getByRole("button", { name: "Suppose the plan succeeds" }).click();
    await expect(verdict(card(page, "C2"))).toHaveText("Conditional");
    await page.getByRole("button", { name: "Show the facts as recorded" }).click();
    await page.locator(".experiment-row").filter({ hasText: "Check the result" }).click();
    await expect(inspector.getByRole("heading", { level: 2 })).toHaveText("Check the result");
    await expect(inspector).toContainText("If it succeeds and the result is observed");
    await expect(inspector).toContainText(
      "C2 changes from Pending verification to Claim not possible",
    );
  });

  test("work rows count only above 0 and name what else a claim needs", async ({ page }) => {
    await page.goto(web.url);
    const rows = page.locator(".work-item");
    await expect(rows.filter({ hasText: "M1" })).toContainText("Makes 1 claim available alone.");
    await rows.first().scrollIntoViewIfNeeded();
    const o2 = page.locator('.work-item:has([data-key="work:O2"])');
    await expect(o2.locator(".list-meta")).toHaveText("Needed by C2, together with O3 and EN2.");
    await expect(o2.locator(".work-count")).toBeHidden();
    // A blocked claim still names what it needs with the row's fact.
    await page.goto(`${web.url}&whatif=O1%3Dviolated`);
    await expect(o2.locator(".list-meta")).toHaveText(
      "Needed by C2, together with O3 and EN2, but C2 is not possible as worded.",
    );
  });

  test("the text view lists headlines and the facts to verify", async ({ page }) => {
    await page.goto(web.url);
    await page.getByRole("button", { name: "Text", exact: true }).click();
    await expect(page.locator(".text-list").first()).toContainText(
      "Treated samples show a rise that chance alone rarely produces.",
    );
    await expect(page.getByRole("heading", { name: /Facts to verify/ })).toBeVisible();
    expect(new URL(page.url()).hash).toContain("view=text");
  });

  test("the tour walks the page by keyboard and hands focus back", async ({ page }) => {
    await page.goto(web.url);
    await page.locator("article.circuit").first().waitFor();
    const opener = page.locator("#tour-start");
    await opener.click();
    const tour = page.getByRole("dialog");
    await expect(tour.getByRole("heading", { level: 2 })).toHaveText("Welcome to fvTrace");
    const total = Number(
      /of (\d+)/.exec((await tour.locator(".tour-count").textContent()) ?? "")?.[1],
    );
    expect(total).toBe(13);
    await page.keyboard.press("ArrowRight");
    await expect(tour.locator(".tour-count")).toHaveText(`2 of ${total}`);
    // The what-if step spotlights a diagram button a reader can press, not an inert mark.
    await pressTimes(page, "ArrowRight", 5);
    await expect(tour.getByRole("heading", { level: 2 })).toHaveText("Ask “what if?”");
    await page.waitForFunction(() => {
      const spot = document.querySelector(".tour-spot")?.getBoundingClientRect();
      const button = document
        .querySelector('.contacts button.switch:not([aria-disabled="true"])')
        ?.getBoundingClientRect();
      if (!spot || !button) return false;
      const x = button.x + button.width / 2;
      const y = button.y + button.height / 2;
      return x > spot.left && x < spot.right && y > spot.top && y < spot.bottom;
    });
    await pressTimes(page, "ArrowRight", total - 7);
    await expect(tour.locator(".tour-count")).toHaveText(`${total} of ${total}`);
    await expect(tour.getByRole("heading", { level: 2 })).toHaveText("End of the tour");
    await page.keyboard.press("ArrowLeft");
    await expect(tour.locator(".tour-count")).toHaveText(`${total - 1} of ${total}`);
    await page.keyboard.press("Escape");
    await expect(tour).toHaveCount(0);
    await expect(opener).toBeFocused();
  });

  test("no tour card covers the part of the page that its step explains; a phone docks each one", async ({
    page,
  }) => {
    await expectTourClear(page, web.url);
  });

  test("the tour stays clear of a filled details panel", async ({ page }) => {
    await expectTourClear(page, `${web.url}&select=claim%3AC2&whatif=O2%3Dchecked`);
  });

  test("a claim's words select for copying; a plain click opens its details", async ({ page }) => {
    await page.goto(web.url);
    const words = card(page, "C1").locator(".sentence");
    const box = await words.boundingBox();
    if (!box) throw new Error("no headline box");
    await page.mouse.move(box.x + 2, box.y + box.height / 4);
    await page.mouse.down();
    await page.mouse.move(box.x + box.width - 2, box.y + box.height / 4, { steps: 8 });
    await page.mouse.up();
    expect(
      await page.evaluate(() => document.getSelection()?.toString().length ?? 0),
    ).toBeGreaterThan(10);
    const inspector = page.locator("#inspector");
    await expect(inspector.getByRole("heading", { level: 2 })).toHaveText(
      "Select a claim, a fact or an experiment",
    );
    await page.evaluate(() => document.getSelection()?.removeAllRanges());
    await words.click();
    await expect(inspector.getByRole("heading", { level: 2 })).toHaveText(
      "The difference between treated and control samples measures the average effect of the treatment.",
    );
  });

  // UI floor (.agent/law/design.md): visible keyboard focus on every control the Tab key reaches.
  test("every control the Tab key reaches shows a focus ring", async ({ page }) => {
    await page.goto(web.url);
    await card(page, "C1").waitFor();
    const { bare, seen } = await focusRings(page, 30);
    expect(seen.size, [...seen].join(", ")).toBeGreaterThanOrEqual(10);
    expect(bare).toEqual([]);
  });

  test("the focus ring of a claim's id runs around its badge", async ({ page }) => {
    await page.goto(web.url);
    const id = card(page, "C1").locator(".tag-id .ref");
    await id.focus();
    const gaps = await id.evaluate((el) => {
      const badge = el.closest(".tag-id")?.getBoundingClientRect();
      if (!badge) throw new Error("no badge");
      const r = el.getBoundingClientRect();
      const offset = Number.parseFloat(getComputedStyle(el).outlineOffset);
      return [
        badge.left - r.left,
        badge.top - r.top,
        r.right - badge.right,
        r.bottom - badge.bottom,
      ].map((inside) => inside + offset);
    });
    // The ring's inner edge lies past the badge's border on every side.
    expect(Math.min(...gaps), gaps.join(", ")).toBeGreaterThanOrEqual(1);
  });

  // Six facts + the end: one line where the card is wide enough, else one column (never a wrapped
  // line, whose end stands apart from the wire).
  test("a claim's diagram runs in one line or one column at every width", async ({ page }) => {
    await page.goto(web.url);
    const c2 = card(page, "C2");
    await expect(c2.locator(".contacts > li")).toHaveCount(7);
    const forms = [];
    for (const width of [1280, 1100, 960, 940, 900, 780, 390]) {
      // One width after another: each lays the same page out again.
      // oxlint-disable-next-line no-await-in-loop
      await page.setViewportSize({ width, height: 900 });
      forms.push([
        width,
        // oxlint-disable-next-line no-await-in-loop
        await c2.locator(".contacts > li").evaluateAll((items) => {
          const at = (/** @type {"left" | "top"} */ side) =>
            new Set(items.map((li) => Math.round(li.getBoundingClientRect()[side]))).size;
          return at("top") === 1 ? "line" : at("left") === 1 ? "column" : "wrapped";
        }),
      ]);
    }
    expect(forms).toEqual([
      [1280, "line"],
      [1100, "line"],
      [960, "line"],
      [940, "column"],
      [900, "column"],
      [780, "column"],
      [390, "column"],
    ]);
  });

  // UI floor (.agent/law/design.md): responsive to mobile = no phone view scrolls sideways.
  // The CPU throttled as on a slow phone (or a loaded host), where each 8 ms mounting step holds one
  // card: only what `mountAll` brings near is there to press or to measure.
  test("a phone shows every view without sideways scrolling", async ({ page }) => {
    const cdp = await page.context().newCDPSession(page);
    await cdp.send("Emulation.setCPUThrottlingRate", { rate: 6 });
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto(web.url);
    await card(page, "C1").waitFor();
    await mountAll(page);
    const views = [["diagrams", await sideways(page)]];
    await page.getByRole("button", { name: "Suppose O2 checked" }).first().click();
    await expect(page.locator("#scenario-text")).toContainText("Showing a what-if");
    await mountAll(page);
    views.push(["what-if", await sideways(page)]);
    await card(page, "C1").getByRole("button", { name: "C1", exact: true }).click();
    await expect(page.locator("#inspector")).toHaveAttribute("data-details", "ready");
    await mountAll(page);
    views.push(["details", await sideways(page)]);
    await page.getByRole("button", { name: "Text", exact: true }).click();
    await mountAll(page);
    views.push(["text", await sideways(page)]);
    expect(views.filter(([, px]) => Number(px) > 0)).toEqual([]);
  });

  // web.md fonts: a verdict chip's symbol centers on its words' capitals (text-box), not on the
  // line box, under the default font + DejaVu Sans (`system-ui` differs per system). Capitals =
  // an inline-block "H" trimmed to cap height on the words' baseline: CSS's own cap metric.
  test("a verdict's symbol centers on its words' capitals in two fonts", async ({ page }) => {
    await page.goto(web.url);
    const pair = card(page, "C1").locator(".tag-pair");
    await expect(pair).toBeVisible();
    // System fonts lay out at once (no web font to await): each read reflows under the font set.
    const fonts = await pair.evaluate((el) => {
      const out = [];
      for (const font of ["", "DejaVu Sans"]) {
        document.body.style.fontFamily = font;
        const [kind, soft] = [...el.children].map((c) => c.getBoundingClientRect());
        const chip = el.children[1];
        const words = chip?.querySelector(".cap-trim");
        const lamp = chip?.firstElementChild?.getBoundingClientRect();
        if (!kind || !soft || !words || !lamp) throw new Error("no verdict chip");
        const h = document.createElement("span");
        h.textContent = "H";
        h.style.display = "inline-block";
        h.style.setProperty("text-box", "trim-both cap alphabetic");
        words.append(h);
        const caps = h.getBoundingClientRect();
        h.remove();
        out.push({
          font,
          heights: kind.height - soft.height,
          offset: (lamp.top + lamp.bottom) / 2 - (caps.top + caps.bottom) / 2,
        });
      }
      document.body.style.fontFamily = "";
      // DejaVu Sans installed: its fallbacks would differ in width.
      const probes = ['"DejaVu Sans", monospace', '"DejaVu Sans", serif'].map((f) => {
        const s = document.createElement("span");
        s.style.font = `20px ${f}`;
        s.textContent = "Pending verification";
        document.body.append(s);
        return s;
      });
      const [mono, serif] = probes.map((s) => s.getBoundingClientRect().width);
      for (const s of probes) s.remove();
      return { out, dejavu: mono === serif };
    });
    expect(fonts.dejavu, "DejaVu Sans is installed").toBe(true);
    for (const f of fonts.out) {
      expect(Math.abs(f.offset), `symbol vs capitals in "${f.font}"`).toBeLessThanOrEqual(0.25);
      expect(Math.abs(f.heights), `chip heights in "${f.font}"`).toBeLessThanOrEqual(0.25);
    }
  });

  // `clickToOpen`'s guard alone: a click that reaches the container while a selection is active
  // (a drag's click is the browser's to deliver or not) leaves the selection unchosen.
  test("a click ending a text selection opens nothing; a plain click opens", async ({ page }) => {
    await page.goto(web.url);
    const words = card(page, "C1").locator(".sentence");
    await expect(words).toBeVisible();
    const hashes = await words.evaluate((el) => {
      const range = document.createRange();
      range.selectNodeContents(el);
      document.getSelection()?.removeAllRanges();
      document.getSelection()?.addRange(range);
      el.dispatchEvent(new MouseEvent("click", { bubbles: true }));
      const selecting = location.hash;
      document.getSelection()?.removeAllRanges();
      el.dispatchEvent(new MouseEvent("click", { bubbles: true }));
      return [selecting, location.hash];
    });
    expect(hashes[0]).not.toContain("select=");
    expect(hashes[1]).toContain("select=claim%3AC1");
  });

  test("reduced motion: no transition or animation runs", async ({ browser }) => {
    const context = await browser.newContext({ reducedMotion: "reduce" });
    const page = await context.newPage();
    await page.goto(web.url);
    await page.locator("article.circuit").first().waitFor();
    await page.locator("#tour-start").click();
    const moving = await page.evaluate(() => {
      // The Working line's spinner is a pseudo-element, drawn while the line shows.
      const working = document.querySelector("#working");
      if (working instanceof HTMLElement) working.hidden = false;
      return [...document.querySelectorAll("*")].flatMap((el) =>
        [undefined, "::before", "::after"].flatMap((pseudo) => {
          const s = getComputedStyle(el, pseudo);
          const durations = s.transitionDuration
            .split(",")
            .concat(s.animationName === "none" ? [] : s.animationDuration.split(","));
          return durations.some((t) => parseFloat(t) > 0)
            ? [`${el.tagName}.${el.className}${pseudo ?? ""}`]
            : [];
        }),
      );
    });
    expect(moving).toEqual([]);
    await context.close();
  });
});

test.describe("the feature fixture", () => {
  test("a conflicting what-if makes every claim on its subject not possible", async ({ page }) => {
    web = await serveFvtrace("fixture");
    await page.goto(`${web.url}&whatif=O4%3Dassumed%2CO5%3Dassumed`);
    const c1 = card(page, "C1");
    await expect(verdict(c1)).toHaveText("Claim not possible");
    // Every verdict chip stands on its own wash (spec.md Decisions, GUI).
    await expect(c1.locator(".tag-soft")).toHaveCSS("background-color", "rgb(217, 221, 226)");
    await expect(c1.locator(".tag-qualifier")).toHaveText("what-if, conflicting what-if");
    // The card names the cause: no fact is false, the what-if supposes both sides (user ruling).
    await expect(c1.locator(".conditions-label").first()).toHaveText("Cannot stand because");
    await expect(c1.locator(".conditions-list").first()).toContainText(
      "X1An animal cannot be sampled once and twice.The what-if supposes O4 and O5, which exclude each other.",
    );
    await expect(page.locator(".how-note")).toHaveText(
      "A claim is also not possible when two facts exclude each other: when it needs both, or when a what-if supposes both.",
    );
    await expect(verdict(card(page, "C3"))).toHaveText("Pending verification");
  });

  test("a claim that needs both sides of an exclusion names it as its reason", async ({ page }) => {
    web = await serveFvtrace("fixture", (t) => {
      const facts = t["facts"];
      const claims = t["claims"];
      if (Array.isArray(facts) && Array.isArray(claims)) {
        facts.push({
          id: "EN9",
          subject: "S",
          kind: "entailment",
          text: "O4 and O5 entail C9.",
          status: "open",
          route: "lean",
        });
        claims.push({
          id: "C9",
          question: "Q1",
          subject: "S",
          level: "descriptive",
          text: "Both samplings hold.",
          needs: ["O4", "O5"],
          entailment: "EN9",
        });
      }
    });
    await page.goto(web.url);
    const c9 = card(page, "C9");
    await expect(verdict(c9)).toHaveText("Claim not possible");
    await expect(c9.locator(".conditions-label").first()).toHaveText("Cannot stand because");
    await expect(c9.locator(".conditions-list").first()).toContainText(
      "C9 needs O4 and O5, which exclude each other.",
    );
  });

  test("a plan names a violated need apart from the facts at their route's ceiling", async ({
    page,
  }) => {
    web = await serveFvtrace("fixture");
    await page.goto(`${web.url}&whatif=O1%3Dviolated`);
    await card(page, "C1").locator(".tag-id").click();
    const notes = page.locator("#inspector .note");
    await expect(notes.filter({ hasText: "Violated:" })).toHaveText(
      "Violated: O1. Reword the claim, or collect new data.",
    );
    await expect(notes.filter({ hasText: "Stays as it is:" })).toHaveText(
      "Stays as it is: O3 (no route allows a stronger status).",
    );
  });

  test("each plan result lists each fact's experiments, a ruling only where one can establish the fact", async ({
    page,
  }) => {
    web = await serveFvtrace("fixture", (t) => {
      const claims = t["claims"];
      const first = Array.isArray(claims) ? /** @type {unknown} */ (claims[0]) : undefined;
      if (isRecord(first)) first["needs"] = ["O1", "O3", "O5"];
    });
    const inspector = page.locator("#inspector");
    const [none, e1] = [
      "No set of suggested experiments raises this claim.Experiments for each factO2: E1 sets checked",
      "The what-if conflicts on this subject, so no plan applies.Experiments for each factO2: E1 sets checked",
    ];
    await page.goto(web.url);
    await card(page, "C2").locator(".tag-id").click();
    await expect(inspector).toContainText(none);
    await expect(inspector).toContainText(
      "No suggested experiment raises EN2. It needs a new experiment.",
    );
    await card(page, "C1").locator(".tag-id").click();
    await expect(inspector).toContainText(
      "No suggested experiment raises O5. It needs a new experiment or a ruling.",
    );
    await page.goto(`${web.url}&whatif=O4%3Dassumed%2CO5%3Dassumed`);
    await card(page, "C2").locator(".tag-id").click();
    await expect(inspector).toContainText(e1);
  });

  test("past the plan limit each fact's experiments stay listed", async ({ page }) => {
    web = await serveFvtrace("fixture", (t) => {
      const experiments = t["experiments"];
      const first = Array.isArray(experiments) ? /** @type {unknown} */ (experiments[0]) : null;
      if (Array.isArray(experiments) && isRecord(first))
        experiments.push(...Array.from({ length: 20 }, (_, i) => ({ ...first, id: `EX${i}` })));
    });
    await page.goto(web.url);
    await card(page, "C2").locator(".tag-id").click();
    await expect(page.locator("#inspector")).toContainText(
      "Too many suggested experiments apply: no best plan is claimed.Experiments for each factO2: E1 sets checked, EX0 sets checked",
    );
  });

  test("an experiment that prepares new data runs before the one that creates it", async ({
    page,
  }) => {
    web = await serveFvtrace("fixture", (t) => {
      const experiments = t["experiments"];
      const creator = Array.isArray(experiments) ? /** @type {unknown} */ (experiments[2]) : null;
      if (!Array.isArray(experiments) || !isRecord(creator)) return;
      experiments.splice(2, 0, {
        ...creator,
        id: "E0",
        title: "Prepare",
        success: { EN3: "proved" },
      });
      creator["requires"] = ["E0"];
    });
    await page.goto(web.url);
    const row = (/** @type {string} */ id) =>
      page.locator("#experiment-list .experiment-meta .ref").filter({ hasText: id });
    const inspector = page.locator("#inspector");
    await row("E0").click();
    await expect(inspector).toContainText(
      "If it succeeds and the result is observedThis also counts the success of E3.",
    );
    await expect(inspector).not.toContainText("Runs after");
    await row("E3").click();
    await expect(inspector).toContainText("Runs after E0.");
    await expect(inspector).not.toContainText("This also counts");
  });

  test("a violated fact lists apart with the claims it blocks", async ({ page }) => {
    web = await serveFvtrace("fixture");
    await page.goto(`${web.url}&whatif=O2%3Dviolated`);
    await expect(page.locator("#blockers")).toBeVisible();
    await expect(page.locator("#blocker-list")).toContainText(
      "O2 The marker rises in treated samples.",
    );
    await expect(page.locator("#blocker-list")).toContainText("Blocks C2.");
    await expect(card(page, "C2").locator(".conditions-label").first()).toHaveText(
      "Cannot stand because",
    );
  });

  test("with violated facts + missing checks, no tour card covers its step", async ({ page }) => {
    // A release-level claim without a release fact draws L-release; O2 violated lists blockers.
    web = await serveFvtrace("fixture", (t) => {
      const claims = t["claims"];
      const first = Array.isArray(claims) ? /** @type {unknown} */ (claims[0]) : undefined;
      if (isRecord(first)) first["level"] = "release";
    });
    await expectTourClear(page, `${web.url}&whatif=O2%3Dviolated`);
  });

  test("an unwaived check shows under What may be missing", async ({ page }) => {
    // A release-level claim without a release fact draws L-release, with no waiver for it.
    web = await serveFvtrace("fixture", (t) => {
      const claims = t["claims"];
      const first = Array.isArray(claims) ? /** @type {unknown} */ (claims[0]) : undefined;
      if (isRecord(first)) first["level"] = "release";
    });
    await page.goto(web.url);
    await expect(page.locator("#checks")).toBeVisible();
    // The engine's message opens with the claim's id; the row shows that id once, as its link.
    await expect(page.locator("#check-list .plain-row").first()).toHaveText(
      /^C1 concerns publication but needs no publication fact/,
    );
  });
});

/**
 * `trace` with a replay notice on each of `ids` (kernel.md § Replay, Notice), as `fvtrace pin
 * --replay` or `verify --run` would leave it.
 * @param {Record<string, unknown>} trace @param {Record<string, string>} reasons id ↦ reason
 */
function withNotices(trace, reasons) {
  for (const key of ["facts", "exclusions"]) {
    const list = trace[key];
    if (!Array.isArray(list)) continue;
    for (const x of list) {
      if (!isRecord(x) || typeof x["id"] !== "string" || !(x["id"] in reasons)) continue;
      const ev = isRecord(x["evidence"]) ? x["evidence"] : { summary: "A planted replay." };
      ev["replay"] = {
        command: ["true"],
        failed: { date: "2026-10-31", reason: reasons[x["id"]] },
      };
      x["evidence"] = ev;
    }
  }
}

test.describe("replay notices", () => {
  test("a fact's failed replay shows under the review line and in its details", async ({
    page,
  }) => {
    web = await serveFvtrace("synthetic", (t) => withNotices(t, { O1: "exit 1" }));
    await page.goto(web.url);
    const line = page.locator("#replays");
    await expect(line).toHaveText(
      "O1's check was run again and failed. Open O1 to see when and why.",
    );
    await card(page, "C1").locator(".contact-label").filter({ hasText: "O1" }).click();
    const inspector = page.locator("#inspector");
    await expect(inspector).toContainText(
      "Its check was run again on 2026-10-31 and failed: the command ended with code 1.",
    );
    await line.getByRole("button", { name: "O1" }).click();
    await expect(inspector.getByRole("heading", { level: 2 })).toHaveText(/./);
    await expect(inspector).toContainText("The receipt matches the project folder.");
  });

  test("several notices, an exclusion's among them, share one line", async ({ page }) => {
    web = await serveFvtrace("fixture", (t) =>
      withNotices(t, { O2: "timeout", X1: "output changed" }),
    );
    await page.goto(web.url);
    await expect(page.locator("#replays")).toHaveText(
      "The checks of O2 and X1 were run again and failed. Open a fact to see when and why.",
    );
    await expect(page.locator("#replays").getByRole("button")).toHaveText(["O2"]);
  });

  test("a notice written while the page is open shows after the next request", async ({ page }) => {
    web = await serveFvtrace();
    await page.goto(web.url);
    await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
    await expect(page.locator("#replays")).toBeHidden();
    // kernel.md V-serve: the view names the notices, so the details request meets 409 + reloads.
    const file = fvtrace(["path"], web.project, web.env);
    /** @type {unknown} */
    const trace = JSON.parse(await readFile(file, "utf8"));
    if (!isRecord(trace)) throw new Error("the trace is not an object");
    withNotices(trace, { O1: "cannot start" });
    await writeFile(file, JSON.stringify(trace, null, 2));
    await card(page, "C1").locator(".contact-label").filter({ hasText: "O1" }).click();
    await expect(page.locator("#inspector")).toContainText(
      "Its check was run again on 2026-10-31 and failed: the command could not start.",
    );
    await expect(page.locator("#replays")).toHaveText(
      "O1's check was run again and failed. Open O1 to see when and why.",
    );
  });
});

test("claims and facts with errors: the page says it cannot show them, with no loading lines", async ({
  page,
}) => {
  web = await serveFvtrace();
  // The record turns ill-formed (an entailment fact cannot be assumed: `fvtrace check` WF-route).
  const path = fvtrace(["path"], web.project, web.env);
  /** @type {unknown} */
  const trace = JSON.parse(await readFile(path, "utf8"));
  if (!isRecord(trace) || !Array.isArray(trace["facts"])) throw new Error("no facts");
  /** @type {unknown} */
  const entailment = trace["facts"].find(
    (/** @type {unknown} */ f) => isRecord(f) && f["kind"] === "entailment",
  );
  if (!isRecord(entailment)) throw new Error("no entailment fact");
  entailment["status"] = "assumed";
  await writeFile(path, JSON.stringify(trace, null, 2));
  await page.goto(web.url);
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("This analysis cannot be shown");
  await expect(page.getByRole("alert")).toHaveText(
    "The claims and facts on record have errors. To see them, run fvtrace check in the project folder.",
  );
  await Promise.all(
    ["Loading the question…", "Showing the facts as recorded."].map((loading) =>
      expect(page.getByText(loading)).toBeHidden(),
    ),
  );
  await expect(page.getByRole("button", { name: "Take the tour" })).toBeHidden();
  const axe = await new AxeBuilder({ page }).analyze();
  expect(axe.violations.map((v) => v.id)).toEqual([]);
});

test("no claims and facts yet, or a record that cannot be read: the page names the command to run", async ({
  page,
}) => {
  web = await serveFvtrace();
  const path = fvtrace(["path"], web.project, web.env);
  const title = page.getByRole("heading", { level: 1 });
  await rm(path);
  await page.goto(web.url);
  await expect(title).toHaveText("This analysis cannot be shown");
  await expect(page.getByRole("alert")).toHaveText(
    "This project has no claims and facts on record yet. To start, run fvtrace init in the project folder.",
  );
  // A folder where the record's file should be: it exists, but it cannot be read as one.
  await mkdir(path);
  await page.reload();
  await expect(title).toHaveText("This analysis cannot be shown");
  await expect(page.getByRole("alert")).toHaveText(
    "The claims and facts on record cannot be read. To see why, run fvtrace check in the project folder.",
  );
});
test("a twelve-fact diagram keeps every tour spotlight clear", async ({ page }, testInfo) => {
  web = await serveFvtrace("synthetic", (t) => {
    const ids = Array.from({ length: 11 }, (_, i) => `F${i}`);
    t["facts"] = [
      ...ids.map((id) => ({
        id,
        subject: "S",
        kind: "statistical",
        text: `${id} holds.`,
        status: "open",
        route: "lean",
      })),
      {
        id: "EN",
        subject: "S",
        kind: "entailment",
        text: "The facts support the claim.",
        status: "open",
        route: "lean",
      },
    ];
    t["claims"] = [
      {
        id: "C0",
        subject: "S",
        question: "Q1",
        level: "descriptive",
        text: "The comparison follows.",
        needs: ids,
        entailment: "EN",
      },
    ];
    t["subjects"] = [{ id: "S", title: "Study", kind: "existing" }];
    t["experiments"] = [];
    t["exclusions"] = [];
    t["waivers"] = [];
    delete t["review"];
  });
  await expectTourClear(page, web.url);
  await page.locator("#tour-start").click();
  await pressTimes(page, "ArrowRight", 5);
  await expect(page.locator("#tour-title")).toHaveText("The facts it needs");
  await page.screenshot({ path: testInfo.outputPath("facts-tour-phone.png") });
});

test("the tour stays clear of a long what-if", async ({ page }) => {
  // The odd facts are open: 150 suppositions, several screens of a phone.
  web = await serveScale("deep", 300);
  const whatif = Array.from({ length: 150 }, (_, i) => `F${2 * i + 1}=proved`).join(",");
  await expectTourClear(page, `${web.url}&whatif=${encodeURIComponent(whatif)}`);
  await expect(page.locator("#scenario")).toHaveClass(/hypothetical/);
});

test("the tour's what-if step finds a symbol to press far down a long diagram", async ({
  page,
}) => {
  // 45 assumed premises, each at its route's best status, then the one fact with a proof to come.
  web = await serveFvtrace("synthetic", (t) => {
    const ids = Array.from({ length: 45 }, (_, i) => `F${i}`);
    const fact = { subject: "S", text: "It holds." };
    Object.assign(t, {
      subjects: [{ id: "S", title: "Study", kind: "existing" }],
      facts: [
        ...ids.map((id) => ({
          ...fact,
          id,
          kind: "statistical",
          status: "assumed",
          route: "human-ruling",
        })),
        { ...fact, id: "EN", kind: "entailment", status: "open", route: "lean" },
      ],
      claims: [
        {
          id: "C0",
          subject: "S",
          question: "Q1",
          level: "descriptive",
          text: "The comparison follows.",
          needs: ids,
          entailment: "EN",
        },
      ],
      experiments: [],
      exclusions: [],
      waivers: [],
    });
    delete t["review"];
  });
  await page.goto(web.url);
  await card(page, "C0").waitFor();
  await page.locator("#tour-start").click();
  await pressTimes(page, "ArrowRight", 6);
  await expect(page.locator("#tour-title")).toHaveText("Ask “what if?”");
  await expect(page.locator('[data-key="switch:C0:EN"]')).toBeVisible();
});

test("a record problem ends the active tour", async ({ page }) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C1").waitFor();
  await page.locator("#tour-start").click();
  await expect(page.locator(".tour-card")).toBeVisible();
  await page.route("**/api/answer", (route) =>
    route.fulfill({
      status: 409,
      json: {
        problem: { kind: "invalid", message: "The claims and facts on record have errors." },
      },
    }),
  );
  // Non-modal: a new view may fail while the tour is active.
  await page.evaluate(() => {
    location.hash = "whatif=O2%3Dchecked";
  });
  await expect(page.locator("#analysis-title")).toHaveText("This analysis cannot be shown");
  await expect(page.locator(".tour-card")).toHaveCount(0);
  await expect(page.locator(".tour-spot")).toHaveCount(0);
  await expect(page.locator(".tour-room")).toHaveCount(0);
});
/** @param {import("@playwright/test").Page} page @param {string} selector
 * @param {string} kind @param {string} id @param {string} text */
async function expectRowClick(page, selector, kind, id, text) {
  const row = page.locator(selector).first();
  await row.scrollIntoViewIfNeeded();
  const point = await row.evaluate((el) => {
    const node = [...el.childNodes].find(
      (n) => n.nodeType === Node.TEXT_NODE && n.textContent?.trim(),
    );
    if (!node?.textContent) throw new Error("no plain text on the row");
    const range = document.createRange();
    range.setStart(node, 0);
    range.setEnd(node, Math.min(node.textContent.length, 12));
    const r = range.getBoundingClientRect();
    return { x: r.x + r.width / 2, y: r.y + r.height / 2 };
  });
  await page.mouse.click(point.x, point.y);
  await expect(page.locator("#inspector h2")).toHaveText(text);
  expect(new URLSearchParams(new URL(page.url()).hash.slice(1)).get("select")).toBe(
    `${kind}:${id}`,
  );
  await page.evaluate(() => history.replaceState(null, "", "#"));
  await page.reload();
  await row.getByRole("button", { name: id, exact: true }).first().press("Enter");
  await expect(page.locator("#inspector h2")).toHaveText(text);
  await page.evaluate(() => history.replaceState(null, "", "#"));
  await page.reload();
}

for (const width of [1280, 390])
  for (const row of ["blocker", "check"])
    test(`${row} rows open from their text at ${width}px`, async ({ page }) => {
      web = await serveFvtrace("fixture", (t) => {
        const facts = t["facts"];
        /** @type {unknown} */
        const o2 = Array.isArray(facts)
          ? facts.find((f) => isRecord(f) && f["id"] === "O2")
          : undefined;
        const claims = t["claims"];
        /** @type {unknown} */
        const c1 = Array.isArray(claims) ? claims[0] : undefined;
        if (!isRecord(o2) || !isRecord(c1)) throw new Error("missing fixture rows");
        o2["status"] = "violated";
        c1["level"] = "release";
      });
      await page.setViewportSize({ width, height: width === 390 ? 844 : 900 });
      await page.goto(web.url);
      await card(page, "C1").waitFor();
      if (row === "blocker")
        await expectRowClick(
          page,
          "#blocker-list .plain-row",
          "fact",
          "O2",
          "The marker rises in treated samples.",
        );
      else
        await expectRowClick(
          page,
          "#check-list .plain-row",
          "claim",
          "C1",
          "The contrast is the treatment effect.",
        );
    });

for (const kind of ["overlooked", "new-data"])
  test(`${kind} groups keep the engine's verdict order`, async ({ page }) => {
    const served = await serveFvtrace("fixture", (t) => {
      const facts = t["facts"];
      const claims = t["claims"];
      if (!Array.isArray(facts) || !Array.isArray(claims)) throw new Error("missing fixture lists");
      for (const [id, subject] of [
        ["MR", "N"],
        ["SR", "S"],
      ])
        facts.push({
          id,
          subject,
          kind: "result",
          route: "runtime-checker",
          status: subject === "N" ? "open" : "checked",
          text: "The recorded result holds.",
          evidence: {
            summary: "A checker receipt.",
            artifacts: [{ path: "proofs/Contrast.lean" }],
            verifier: "Checker",
            statement: "result holds",
          },
        });
      claims.push(
        {
          id: "C4",
          subject: "N",
          question: "Q1",
          level: "descriptive",
          needs: ["MR"],
          restates: true,
          text: "The checked new-cohort result holds.",
        },
        {
          id: "C5",
          subject: "S",
          question: "Q1",
          level: "descriptive",
          needs: ["O2"],
          restates: true,
          text: "An open direction.",
          latent: true,
        },
        {
          id: "C6",
          subject: "S",
          question: "Q1",
          level: "descriptive",
          needs: ["SR"],
          restates: true,
          text: "A checked direction.",
          latent: true,
        },
      );
    });
    web = served;
    /** @type {unknown} */
    const envelope = JSON.parse(
      fvtrace(["eval", "--whatif", "MR=checked"], served.project, served.env),
    );
    const claims = isRecord(envelope) ? envelope["claims"] : undefined;
    /** @type {Map<string, string>} */
    const states = new Map();
    for (const c of Array.isArray(claims) ? claims : [])
      if (isRecord(c) && typeof c["id"] === "string" && typeof c["final"] === "string")
        states.set(c["id"], c["final"]);
    expect([states.get("C6"), states.get("C5"), states.get("C4"), states.get("C3")]).toEqual([
      "can",
      "open",
      "can",
      "open",
    ]);
    await page.goto(`${web.url}&whatif=MR%3Dchecked`);
    const title = kind === "overlooked" ? "Overlooked directions" : "On new data: New cohort";
    const group = page
      .locator("#board .group")
      .filter({ has: page.locator(".group-title").filter({ hasText: title }) });
    await group.scrollIntoViewIfNeeded();
    await expect(group.locator(".claim-head .tag-id")).toHaveText(
      kind === "overlooked" ? ["C6", "C5"] : ["C4", "C3"],
    );
  });
