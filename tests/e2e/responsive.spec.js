// The GUI's responsiveness, functional half (`.agent/contracts/kernel.md` U-select, U-update,
// U-long, U-access, U-busy, U-coalesce; the times = tools/scale-gui.mjs): a selection or an
// answer keeps every unchanged card's element, long lists mount as they come near and stay
// reachable by keyboard, a request past 1 s shows that the page is working, one evaluation runs
// at a time and the newest wins.
import { test, expect } from "@playwright/test";
import { readFile, rm, writeFile } from "node:fs/promises";
import { fvtrace, isRecord, serveFvtrace, serveScale } from "./fvtrace-server.js";
import { card, verdict } from "./selectors.js";

/** @type {{ url: string, close: () => Promise<void> }} */
let web;
test.afterEach(async () => {
  await web.close();
});

/** Tags every card element now on the board (a property, not an attribute: a new element lacks
 * it). @param {import("@playwright/test").Page} page */
const tagCards = (page) =>
  page.evaluate(() => {
    for (const el of document.querySelectorAll("article.circuit"))
      Reflect.set(el, "fvtraceTag", el.querySelector(".claim-head .tag-id")?.textContent);
  });

/** @param {import("@playwright/test").Page} page */
const tagged = (page) =>
  page.evaluate(() => {
    /** @type {{ kept: string[], fresh: string[] }} */
    const out = { kept: [], fresh: [] };
    for (const el of document.querySelectorAll("article.circuit")) {
      const id = el.querySelector(".claim-head .tag-id")?.textContent ?? "";
      (Reflect.get(el, "fvtraceTag") === id ? out.kept : out.fresh).push(id);
    }
    out.kept.sort();
    out.fresh.sort();
    return out;
  });

/** Holds each answer to a what-if request (no `details`) until `release`; counts them and the
 * most in flight at once. @param {import("@playwright/test").Page} page */
async function holdEvaluations(page) {
  /** @type {(() => void)[]} */
  const held = [];
  const seen = { specs: /** @type {string[]} */ ([]), inFlight: 0, most: 0 };
  await page.route("**/api/answer", async (route) => {
    /** @type {unknown} */
    const body = JSON.parse(route.request().postData() ?? "{}");
    /** @type {unknown} */
    const details = isRecord(body) ? body["details"] : undefined;
    /** @type {unknown} */
    const whatif = isRecord(body) ? body["whatif"] : undefined;
    if (details !== undefined || whatif === "") return route.continue();
    seen.specs.push(String(whatif));
    seen.inFlight++;
    seen.most = Math.max(seen.most, seen.inFlight);
    await new Promise((resolve) => held.push(() => resolve(undefined)));
    await route.continue();
    seen.inFlight--;
  });
  return { seen, release: () => held.splice(0).forEach((go) => go()) };
}

test("a selection moves the highlight and keeps every card's element", async ({ page }) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C3").waitFor();
  await tagCards(page);
  await card(page, "C2").locator(".claim-head .tag-id .ref").click();
  await expect(card(page, "C2")).toHaveClass(/selected/);
  await expect(page.locator("#inspector h2")).toBeVisible();
  await card(page, "C1").locator(".claim-head .tag-id .ref").click();
  await expect(card(page, "C1")).toHaveClass(/selected/);
  await expect(card(page, "C2")).not.toHaveClass(/selected/);
  await expect(card(page, "C2").locator(".claim-head .tag-id .ref")).toHaveAttribute(
    "aria-pressed",
    "false",
  );
  expect(await tagged(page)).toEqual({ kept: ["C1", "C2", "C3"], fresh: [] });
});

test("a what-if replaces only the cards whose content changed", async ({ page }) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C3").waitFor();
  await tagCards(page);
  await card(page, "C2").getByRole("button", { name: "Suppose O2 checked" }).click();
  await expect(page.locator("#scenario-text")).toContainText("suppose O2 is verified");
  await expect(page.locator("body")).not.toHaveAttribute("aria-busy");
  // O2 sits on C2's diagram alone: C1 + C3 keep their elements.
  expect(await tagged(page)).toEqual({ kept: ["C1", "C3"], fresh: ["C2"] });
});

test("a long board mounts as it comes near, names each position and stays reachable", async ({
  page,
}) => {
  // Mounting 300 cards by scrolling: at load about 2.4× on 8 CPUs, 282 were mounted at 60 s.
  test.setTimeout(180_000);
  web = await serveScale("wide", 300);
  await page.setViewportSize({ width: 1280, height: 800 });
  await page.goto(web.url);
  const cards = page.locator("article.circuit");
  await cards.first().waitFor();
  const first = await cards.count();
  expect(first).toBeGreaterThan(0);
  expect(first).toBeLessThan(300);
  await expect(cards.first()).toHaveAttribute("aria-posinset", "1");
  await expect(cards.first()).toHaveAttribute("aria-setsize", "300");
  // Keyboard: focus inside the last mounted cards mounts the next ones before Tab needs them.
  const last = cards.nth(first - 1).locator(".claim-head .tag-id .ref");
  await last.focus();
  await expect.poll(() => cards.count()).toBeGreaterThan(first);
  // Scrolling down the board mounts every card: its end comes near again and again.
  await expect
    .poll(
      async () => {
        await cards.last().scrollIntoViewIfNeeded();
        return cards.count();
      },
      { timeout: 120_000 },
    )
    .toBe(300);
  await expect(cards.last()).toHaveAttribute("aria-posinset", "300");
});

test("a request past 1 s shows that the page is working, until its answer", async ({ page }) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C3").waitFor();
  const { release } = await holdEvaluations(page);
  await card(page, "C2").getByRole("button", { name: "Suppose O2 checked" }).click();
  await expect(page.locator("body")).toHaveAttribute("aria-busy", "true");
  await expect(page.locator("#working")).toBeHidden();
  await expect(page.locator("#working")).toBeVisible({ timeout: 3000 });
  release();
  await expect(page.locator("#scenario-text")).toContainText("suppose O2 is verified");
  await expect(page.locator("#working")).toBeHidden();
  await expect(page.locator("body")).not.toHaveAttribute("aria-busy");
});

test("one evaluation at a time: A → B → A sends A, then A + B, never B alone", async ({ page }) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C3").waitFor();
  const { seen, release } = await holdEvaluations(page);
  const c2 = card(page, "C2");
  await c2.getByRole("button", { name: "Suppose O2 checked" }).click();
  await expect.poll(() => seen.specs.length).toBe(1);
  await c2.getByRole("button", { name: "Suppose O3 checked" }).click();
  await c2.getByRole("button", { name: "Suppose O2 checked" }).click();
  // Each click stacks onto the newest request: the second (O3 + O2) waits behind the first and
  // the third (O2 + O3) replaces it.
  expect(seen.specs).toEqual(["O2=checked"]);
  release();
  await expect.poll(() => seen.specs.length).toBe(2);
  release();
  await expect(page.locator("#scenario-text")).toContainText("suppose O2 is verified");
  await expect(page.locator("#scenario-text")).toContainText("O3 is verified");
  await expect(page.locator("body")).not.toHaveAttribute("aria-busy");
  expect(seen.specs).toEqual(["O2=checked", "O2=checked,O3=checked"]);
  expect(seen.most).toBe(1);
});

test("a symbol clicked while an answer is pending stacks onto that request", async ({ page }) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C3").waitFor();
  const { seen, release } = await holdEvaluations(page);
  const c2 = card(page, "C2");
  await c2.getByRole("button", { name: "Suppose O2 checked" }).click();
  await expect.poll(() => seen.specs.length).toBe(1);
  // O2's answer is still held: the shown view is the recorded one.
  await c2.getByRole("button", { name: "Suppose O3 checked" }).click();
  release();
  await expect.poll(() => seen.specs.length).toBe(2);
  release();
  await expect(c2.getByRole("button", { name: "Restore the recorded status of O2" })).toBeVisible();
  await expect(c2.getByRole("button", { name: "Restore the recorded status of O3" })).toBeVisible();
  expect(seen.specs).toEqual(["O2=checked", "O3=checked,O2=checked"]);
});

test("details stay absent while pending; an older selection's answer is dropped", async ({
  page,
}) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C3").waitFor();
  /** @type {(() => void)[]} */
  const held = [];
  await page.route("**/api/answer", async (route) => {
    const body = route.request().postData() ?? "";
    if (body.includes('"details":"claim:C2"'))
      await new Promise((resolve) => held.push(() => resolve(undefined)));
    await route.continue();
  });
  await card(page, "C2").locator(".claim-head .tag-id .ref").click();
  await expect(page.locator("#inspector")).toHaveAttribute("aria-busy", "true");
  await expect(page.locator("#inspector")).not.toContainText("Run ");
  await card(page, "C1").locator(".claim-head .tag-id .ref").click();
  await expect(page.locator("#inspector")).not.toHaveAttribute("aria-busy");
  const shown = await page.locator("#inspector").textContent();
  held.splice(0).forEach((go) => go());
  await page.evaluate(() => new Promise((resolve) => setTimeout(resolve, 500)));
  expect(await page.locator("#inspector").textContent()).toBe(shown);
  await expect(page.locator("#inspector .claim-tag .tag-id")).toHaveText("C1");
});

test("the find route reaches a claim that is not mounted, selects it and focuses it", async ({
  page,
}) => {
  web = await serveScale("wide", 300);
  await page.goto(web.url);
  await page.locator("article.circuit").first().waitFor();
  await expect(card(page, "C290")).toHaveCount(0);
  await expect(page.locator("#find-results")).toBeHidden();
  await page.locator("#find").fill("C290");
  await expect(page.locator("#find-count")).toHaveText("1 match.");
  await page.locator("#find").press("Enter");
  await expect(card(page, "C290")).toHaveClass(/selected/);
  await expect(card(page, "C290").locator(".claim-head .tag-id .ref")).toBeFocused();
  await expect(page.locator("#inspector .claim-tag .tag-id")).toHaveText("C290");
  await expect(card(page, "C290")).toHaveAttribute("aria-posinset", "291");
  // A search without a match says so; Escape clears the field and its count.
  await page.locator("#find").fill("no such words anywhere");
  await expect(page.locator("#find-count")).toHaveText(
    "No claim, fact or experiment matches “no such words anywhere”.",
  );
  await page.locator("#find").press("Escape");
  await expect(page.locator("#find")).toHaveValue("");
  await expect(page.locator("#find-count")).toBeHidden();
});

test("a board the reader has scrolled past stays as it is; its end mounts more once in view", async ({
  page,
}) => {
  web = await serveScale("wide", 3000);
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(web.url);
  const cards = page.locator("article.circuit");
  await cards.first().waitFor();
  await page.evaluate(() => new Promise((resolve) => setTimeout(resolve, 500)));
  const loaded = await cards.count();
  await page.locator("#experiments-heading").evaluate((el) => el.scrollIntoView());
  await page.evaluate(() => new Promise((resolve) => setTimeout(resolve, 1500)));
  expect(await cards.count()).toBe(loaded);
  await page.evaluate(() => window.scrollBy(0, -400));
  await expect.poll(() => cards.count()).toBeGreaterThan(loaded);
  await page.evaluate(() => new Promise((resolve) => setTimeout(resolve, 1500)));
  expect(await cards.count()).toBeLessThan(3000);
});

test("a deep card's long list names each position and keeps a late contact's focus", async ({
  page,
}) => {
  web = await serveScale("deep", 300);
  await page.goto(web.url);
  const contacts = page.locator("article.circuit .contacts > li.contact");
  await contacts.first().waitFor();
  await expect(contacts.first()).toHaveAttribute("aria-posinset", "1");
  await expect(contacts.first()).toHaveAttribute("aria-setsize", "301");
  // Keyboard into the list until F251 mounts, then press it: its what-if rebuilds the card.
  const late = page.locator('[data-key="switch:C0:F251"]');
  await expect
    .poll(async () => {
      await contacts.last().locator("button.switch").focus();
      return late.count();
    })
    .toBe(1);
  await late.focus();
  await late.press("Enter");
  await expect(page.locator("#scenario-text")).toContainText("suppose F251 is proved");
  await expect(page.locator("body")).not.toHaveAttribute("aria-busy");
  await expect(page.locator('[data-key="switch:C0:F251"]')).toBeFocused();
});

test("an excluded-pair answer for an earlier view never reaches the card", async ({ page }) => {
  // C needs F1, F2, F3; X1 (F1 + F2) is asserted at first, then the file asserts X2 instead.
  const served = await serveFvtrace("synthetic", (t) => {
    Object.assign(t, {
      analysis: { id: "A", title: "Original pair", summary: "Pair request ordering" },
      subjects: [{ id: "S", title: "Study", kind: "existing" }],
      questions: [{ id: "Q", title: "Question", text: "What follows?" }],
      facts: [
        ...["F1", "F2", "F3"].map((id) => ({
          id,
          subject: "S",
          kind: "statistical",
          text: `${id} holds.`,
          status: "open",
          route: "human-ruling",
        })),
        {
          id: "EN",
          subject: "S",
          kind: "entailment",
          text: "The facts support the claim.",
          status: "open",
          route: "lean",
        },
      ],
      claims: [
        {
          id: "C",
          subject: "S",
          question: "Q",
          level: "descriptive",
          text: "The claim holds.",
          needs: ["F1", "F2", "F3"],
          entailment: "EN",
        },
      ],
      experiments: [],
      waivers: [],
      exclusions: [
        {
          id: "X1",
          subject: "S",
          between: ["F1", "F2"],
          text: "Original pair X1.",
          status: "assumed",
          route: "human-ruling",
        },
        {
          id: "X2",
          subject: "S",
          between: ["F2", "F3"],
          text: "Replacement pair X2.",
          status: "open",
          route: "human-ruling",
        },
      ],
    });
    delete t["review"];
  });
  web = served;
  /** @type {(() => void) | undefined} */
  let release;
  let first = true;
  await page.route("**/api/answer", async (route) => {
    const body = route.request().postData() ?? "";
    if (first && body.includes('"details":"claim:C"')) {
      first = false;
      const response = await route.fetch();
      await new Promise((resolve) => {
        release = () => resolve(undefined);
      });
      await route.fulfill({ response });
    } else await route.continue();
  });
  await page.goto(web.url);
  await expect.poll(() => release !== undefined).toBe(true);
  // The file changes: X1 no longer asserted, X2 asserted. A what-if, then back to the recorded view.
  const file = fvtrace(["path"], served.project, served.env);
  /** @type {unknown} */
  const trace = JSON.parse(await readFile(file, "utf8"));
  /** @type {unknown} */
  const exclusions = isRecord(trace) ? trace["exclusions"] : undefined;
  /** @type {unknown[]} */
  const list = Array.isArray(exclusions) ? exclusions : [];
  const [x1, x2] = list;
  if (!isRecord(x1) || !isRecord(x2)) throw new Error("the trace lost its exclusions");
  x1["status"] = "open";
  x2["status"] = "assumed";
  await writeFile(file, JSON.stringify(trace));
  await page.locator('[data-key="switch:C:F1"]').click();
  await expect(page.locator("#scenario-text")).toContainText("suppose F1");
  await page.locator("#reset").click();
  await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
  await expect(page.locator(".circuit .exclusion-id")).toHaveText(["X2"]);
  release?.();
  await page.evaluate(() => new Promise((resolve) => setTimeout(resolve, 1500)));
  await expect(page.locator(".circuit .exclusion-id")).toHaveText(["X2"]);
});

test("a chosen match of another question no longer says so once the board shows it", async ({
  page,
}) => {
  web = await serveFvtrace("synthetic", (t) => {
    /** @type {unknown} */
    const questions = t["questions"];
    if (Array.isArray(questions))
      questions.push({ id: "Q2", title: "New cohort", text: "Does the new cohort show it?" });
    /** @type {unknown} */
    const claims = t["claims"];
    for (const c of Array.isArray(claims) ? claims : [])
      if (isRecord(c) && c["id"] === "C3") c["question"] = "Q2";
  });
  await page.goto(web.url);
  await card(page, "C1").waitFor();
  await page.locator("#find").fill("C3");
  await expect(page.locator("#find-results")).toContainText("In another question: New cohort");
  await page.locator("#find").press("Enter");
  await expect(card(page, "C3")).toHaveClass(/selected/);
  await expect(page.locator("#find-results")).not.toContainText("In another question");
  expect(new URLSearchParams(new URL(page.url()).hash.slice(1)).get("q")).toBe("Q2");
  await page.reload();
  await expect(card(page, "C3")).toHaveClass(/selected/);
  await expect(page.locator('#questions [aria-current="true"]')).toContainText("New cohort");
});

test("every list shows its size above it", async ({ page }) => {
  web = await serveScale("wide", 300);
  await page.goto(web.url);
  await page.locator("article.circuit").first().waitFor();
  await expect(page.locator(".board .group .list-count")).toHaveText("300 claims");
  await expect(page.locator("#work-count")).toHaveText("300 facts");
  await expect(page.locator("#experiment-count")).toHaveText("0 experiments");
});
test("an action while a symbol answer is pending expands the shown view", async ({ page }) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C2").waitFor();
  await page.locator('[data-key="experiment:E3"]').click();
  await expect(page.locator("#inspector")).toHaveAttribute("data-details", "ready");
  /** @type {(() => void) | undefined} */
  let release;
  /** @type {Record<string, unknown>[]} */
  const requests = [];
  await page.route("**/api/answer", async (route) => {
    /** @type {unknown} */
    const body = JSON.parse(route.request().postData() ?? "{}");
    if (isRecord(body) && body["details"] === undefined) {
      requests.push(body);
      if (body["action"] === undefined && body["whatif"] === "O2=checked")
        await new Promise((resolve) => {
          release = () => resolve(undefined);
        });
    }
    await route.continue();
  });
  await card(page, "C2").getByRole("button", { name: "Suppose O2 checked" }).click();
  await expect.poll(() => release !== undefined).toBe(true);
  await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
  await page
    .locator("#inspector")
    .getByRole("button", { name: "Suppose it succeeds", exact: true })
    .click();
  release?.();
  await expect(page.locator("#scenario-text")).toContainText("M1 is verified");
  expect(requests.find((r) => r["action"] === "success:E3")?.["whatif"]).toBe("");
  await expect(page.locator("#scenario-text")).not.toContainText("O2 is verified");
});

test("a refused action leaves the address on the shown view, not a superseded what-if", async ({
  page,
}) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C2").waitFor();
  await page.locator('[data-key="experiment:E3"]').click();
  await expect(page.locator("#inspector")).toHaveAttribute("data-details", "ready");
  /** @type {(() => void) | undefined} */
  let release;
  await page.route("**/api/answer", async (route) => {
    /** @type {unknown} */
    const body = JSON.parse(route.request().postData() ?? "{}");
    if (isRecord(body) && body["action"] !== undefined)
      return route.fulfill({
        status: 400,
        json: { problem: { kind: "action", message: "No such action" } },
      });
    if (isRecord(body) && body["details"] === undefined && body["whatif"] === "O2=checked")
      await new Promise((resolve) => {
        release = () => resolve(undefined);
      });
    return route.continue();
  });
  await card(page, "C2").getByRole("button", { name: "Suppose O2 checked" }).click();
  await expect.poll(() => release !== undefined).toBe(true);
  await page
    .locator("#inspector")
    .getByRole("button", { name: "Suppose it succeeds", exact: true })
    .click();
  // One evaluation in flight: the action waits for the symbol's answer, which it supersedes.
  release?.();
  await expect(page.locator("#error")).toHaveText("No such action");
  // web.md: the address hash holds the view; the page shows the facts as recorded.
  await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
  await expect.poll(() => new URL(page.url()).hash).not.toContain("whatif=");
  await page.reload();
  await card(page, "C2").waitFor();
  await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
});

for (const mismatch of ["overrides", "header"])
  test(`details for another ${mismatch} view stay pending`, async ({ page }) => {
    const served = await serveFvtrace();
    web = served;
    await page.goto(web.url);
    await page.locator("article.circuit").first().scrollIntoViewIfNeeded();
    await card(page, "C2").waitFor();
    const foreign = fvtrace(
      ["eval", "--whatif", "O2=checked,O3=checked,EN2=proved", "--details", "claim:C2"],
      served.project,
      served.env,
    );
    let delivered = false;
    await page.route("**/api/answer", async (route) => {
      /** @type {unknown} */
      const request = JSON.parse(route.request().postData() ?? "{}");
      if (isRecord(request) && request["details"] === "claim:C2") {
        const response = await route.fetch();
        await route.fulfill({
          response,
          ...(mismatch === "overrides"
            ? { body: foreign }
            : { headers: { ...response.headers(), "x-fvtrace-view": "another-view" } }),
        });
        delivered = true;
      } else await route.continue();
    });
    await card(page, "C2").locator(".claim-head .tag-id .ref").click();
    await expect.poll(() => delivered).toBe(true);
    await expect(page.locator("body")).not.toHaveAttribute("aria-busy");
    await expect(page.locator("#inspector")).toHaveAttribute("data-details", "pending");
    await expect(page.locator("#inspector")).not.toContainText(
      "No set of suggested experiments raises this claim.",
    );
  });

test("Back retains the record-problem view until a later envelope", async ({ page }) => {
  const served = await serveFvtrace();
  web = served;
  await page.goto(web.url);
  await card(page, "C1").waitFor();
  await card(page, "C1").locator(".claim-head .tag-id .ref").click();
  await expect(page.locator("#inspector")).toHaveAttribute("data-details", "ready");
  let broken = true;
  /** @type {(() => void) | undefined} */
  let release;
  await page.route("**/api/answer", async (route) => {
    if (broken) {
      await route.fulfill({
        status: 409,
        json: {
          problem: { kind: "invalid", message: "The claims and facts on record have errors." },
        },
      });
    } else {
      if (!release)
        await new Promise((resolve) => {
          release = () => resolve(undefined);
        });
      await route.continue();
    }
  });
  await card(page, "C2").locator(".claim-head .tag-id .ref").click();
  await expect(page.locator("#analysis-title")).toHaveText("This analysis cannot be shown");
  broken = false;
  await page.goBack();
  // Two frames after popstate: no real server reply can race the history-only render.
  await page.evaluate(
    () => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))),
  );
  await expect(page.locator("#analysis-title")).toHaveText("This analysis cannot be shown");
  await expect(page.locator("#board")).toBeHidden();
  await expect.poll(() => release !== undefined).toBe(true);
  const restored = page.waitForResponse((response) => {
    if (!response.url().endsWith("/api/answer")) return false;
    /** @type {unknown} */
    const request = JSON.parse(response.request().postData() ?? "{}");
    return isRecord(request) && request["details"] === undefined;
  });
  release?.();
  await restored;
  await expect(page.locator("#analysis-title")).toHaveText("Synthetic study");
  await expect(page.locator("#board")).toBeVisible();
});
test("a Text-layout selection has its highlight and pressed state", async ({ page }) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C2").waitFor();
  await page.getByRole("button", { name: "Text", exact: true }).click();
  const row = page.locator('.text-row:has([data-key="text:C2"])');
  await row.locator('[data-key="text:C2"]').click();
  await expect(row).toHaveClass(/selected/);
  await expect(row.locator('[data-key="text:C2"]')).toHaveAttribute("aria-pressed", "true");
  await page.locator('[data-key="text:C1"]').click();
  await expect(row).not.toHaveClass(/selected/);
  await expect(row.locator('[data-key="text:C2"]')).toHaveAttribute("aria-pressed", "false");
});

test("prospective subjects with equal titles keep distinct board groups", async ({ page }) => {
  web = await serveFvtrace("synthetic", (t) => {
    const subjects = t["subjects"];
    const facts = t["facts"];
    const claims = t["claims"];
    const experiments = t["experiments"];
    if (
      !Array.isArray(subjects) ||
      !Array.isArray(facts) ||
      !Array.isArray(claims) ||
      !Array.isArray(experiments)
    )
      throw new Error("missing collections");
    /** @type {unknown} */
    const subject = subjects.find((s) => isRecord(s) && s["id"] === "N");
    /** @type {unknown} */
    const creator = experiments.find((e) => isRecord(e) && e["id"] === "E3");
    if (!isRecord(subject) || !isRecord(creator)) throw new Error("missing new-data fixture");
    subjects.push({ ...subject, id: "N2", createdBy: "E5" });
    facts.push({
      id: "M2",
      subject: "N2",
      kind: "result",
      text: "The second cohort shows a rise.",
      status: "open",
      route: "runtime-checker",
    });
    claims.push({
      id: "C4",
      question: "Q1",
      subject: "N2",
      level: "descriptive",
      text: "The second new cohort shows a rise.",
      needs: ["M2"],
      restates: true,
    });
    experiments.push({
      ...creator,
      id: "E5",
      subject: "N2",
      title: "Collect the second cohort",
      success: { M2: "checked" },
      failure: { M2: "violated" },
    });
  });
  await page.goto(web.url);
  await card(page, "C1").waitFor();
  await expect(card(page, "C3")).toHaveCount(1);
  await expect(card(page, "C4")).toHaveCount(1);
  await expect(
    page.locator(".group-title").filter({ hasText: "On new data: New cohort" }),
  ).toHaveCount(2);
});

test("a selected focused card reordered outside its lazy window stays mounted", async ({
  page,
}) => {
  web = await serveScale("wide", 300);
  await page.goto(web.url);
  await page.locator("article.circuit").first().waitFor();
  await page.locator("#find").fill("C290");
  await page.locator("#find").press("Enter");
  await expect(card(page, "C290")).toHaveClass(/selected/);
  const control = page.locator('[data-key="switch:C290:E290"]');
  await control.focus();
  await control.press("Enter");
  await expect(page.locator("#scenario-text")).toContainText("E290 is proved");
  await expect(page.locator("body")).not.toHaveAttribute("aria-busy");
  await expect(card(page, "C290")).toHaveClass(/selected/);
  await expect(control).toBeFocused();
});
test("a work row mounts its long Needed by list on demand", async ({ page }) => {
  web = await serveScale("hub", 300);
  const url = new URL(web.url);
  const token = new URLSearchParams(url.hash.slice(1)).get("token");
  const response = await page.request.post(new URL("api/answer", url).href, {
    headers: { Authorization: `Bearer ${token}` },
    data: { whatif: "" },
  });
  /** @type {unknown} */
  const envelope = await response.json();
  /** @type {unknown} */
  const work = isRecord(envelope) ? envelope["work"] : undefined;
  /** @type {unknown} */
  const hub = Array.isArray(work) ? work.find((w) => isRecord(w) && w["fact"] === "H") : undefined;
  expect(isRecord(hub) && Array.isArray(hub["gates"]) ? hub["gates"].length : -1).toBe(300);
  await page.goto(web.url);
  await page.locator("article.circuit").first().waitFor();
  const row = page.locator('.work-item:has([data-key="work:H"])');
  await row.waitFor({ state: "attached" });
  expect(await row.evaluate((el) => el.getBoundingClientRect().top > innerHeight)).toBe(true);
  const refs = row.locator('[data-key^="ref:claim:"]');
  expect(await refs.count()).toBeGreaterThan(0);
  expect(await refs.count()).toBeLessThanOrEqual(40);
  await expect(row.locator(".lazy-end:not([hidden])")).toHaveCount(1);
  await expect(row).toContainText("Needed by C0, together with F0 and E0.");
  await expect
    .poll(async () => {
      await refs.last().focus();
      return refs.count();
    })
    .toBe(300);
  await expect(row).toContainText("Needed by C299, together with F299 and E299.");
});

/** The trace on record, to edit + write back while the page is open.
 * @param {{ project: string, env: NodeJS.ProcessEnv }} served */
async function record({ project, env }) {
  const file = fvtrace(["path"], project, env);
  /** @type {unknown} */
  const trace = JSON.parse(await readFile(file, "utf8"));
  if (!isRecord(trace)) throw new Error("the trace is not an object");
  return { file, trace, write: () => writeFile(file, JSON.stringify(trace)) };
}

/** The item `id` of the trace's list `key`. @param {Record<string, unknown>} t
 * @param {string} key @param {string} id @returns {Record<string, unknown>} */
function item(t, key, id) {
  const list = t[key];
  /** @type {unknown} */
  const found = Array.isArray(list) ? list.find((x) => isRecord(x) && x["id"] === id) : undefined;
  if (!isRecord(found)) throw new Error(`no ${id} in ${key}`);
  return found;
}

/** Runs `meet` as the first details request for `of` starts, then answers it: the answer read
 * after `meet` (`late`), or the one that the server gave before it.
 * @param {import("@playwright/test").Page} page @param {string} of
 * @param {() => Promise<void>} meet @param {{ late?: boolean }} [opts]
 * @returns {Promise<string[]>} the `what-if` of each details request for `of`, as they come */
async function atDetails(page, of, meet, { late = true } = {}) {
  /** @type {string[]} */
  const asked = [];
  await page.route("**/api/answer", async (route) => {
    /** @type {unknown} */
    const body = JSON.parse(route.request().postData() ?? "{}");
    if (!isRecord(body) || body["details"] !== of) return route.continue();
    if (asked.push(String(body["whatif"])) > 1) return route.continue();
    if (late) {
      await meet();
      return route.continue();
    }
    const response = await route.fetch();
    await meet();
    return route.fulfill({ response });
  });
  return asked;
}

/** The fixture with C1 needing both sides of its exclusion X1. */
const excluded = () =>
  serveFvtrace("fixture", (t) => {
    const needs = item(t, "claims", "C1")["needs"];
    if (Array.isArray(needs)) needs.push("O4", "O5");
  });
const pairs = (/** @type {import("@playwright/test").Page} */ page) =>
  card(page, "C1").locator(".exclusion-id");

test("a card kept across a what-if still names the facts that exclude each other", async ({
  page,
}) => {
  web = await excluded();
  // O2 sits on C2 alone: C1 keeps its element while its first request still waits.
  const asked = await atDetails(
    page,
    "claim:C1",
    async () => {
      await page.locator('[data-key="switch:C2:O2"]').click();
      await expect(page.locator("#scenario-text")).toContainText("suppose O2");
    },
    { late: false },
  );
  await page.goto(web.url);
  await expect(pairs(page)).toHaveText(["X1"]);
  expect(asked).toEqual(["", "O2=checked"]);
});

test("a card's own request meets a changed record: the page shows the new one", async ({
  page,
}) => {
  const served = await excluded();
  web = served;
  await atDetails(page, "claim:C1", async () => {
    const { trace, write } = await record(served);
    Object.assign(trace, { analysis: { id: "A", title: "Updated study", summary: "New." } });
    await write();
  });
  await page.goto(web.url);
  await expect(page.locator("#analysis-title")).toHaveText("Updated study");
  await expect(pairs(page)).toHaveText(["X1"]);
});

test("a record that is gone takes the old analysis with it, whichever request finds out", async ({
  page,
}) => {
  const served = await excluded();
  web = served;
  await atDetails(page, "claim:C1", async () => {
    const { file } = await record(served);
    await rm(file);
  });
  await page.goto(web.url);
  await expect(page.locator("#analysis-title")).toHaveText("This analysis cannot be shown");
  await expect(page.getByRole("alert")).toHaveText(
    "This project has no claims and facts on record yet. To start, run fvtrace init in the project folder.",
  );
  await expect(page.locator("#analysis-summary")).toBeHidden();
  await expect(page.locator("#review")).toBeHidden();
  await expect(page.locator("#replays")).toBeHidden();
});

/** The record changes so that it refuses O2 = checked: a proof is now O2's only route.
 * @param {{ project: string, env: NodeJS.ProcessEnv }} served */
async function refuseO2({ project, env }) {
  const { trace, write } = await record({ project, env });
  item(trace, "facts", "O2")["route"] = "lean";
  item(trace, "experiments", "E1")["success"] = { O2: "proved" };
  await write();
}

test("a selection finds that the changed record refuses the what-if on screen", async ({
  page,
}) => {
  const served = await serveFvtrace();
  web = served;
  await page.goto(`${web.url}&whatif=O2%3Dchecked%2CO3%3Dchecked%2CEN2%3Dproved`);
  await expect(verdict(card(page, "C2"))).toHaveText("Conditional");
  await refuseO2(served);
  await card(page, "C1").locator(".tag-id .ref").click();
  await expect(page.locator("#error")).toHaveText(
    "O2 cannot reach checked by route lean. This page shows the facts as recorded instead.",
  );
  await expect(verdict(card(page, "C2"))).toHaveText("Pending verification");
  await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
  expect(new URL(page.url()).hash).not.toContain("whatif=");
});

test("a refused what-if over a record that cannot be shown says why, and only that", async ({
  page,
}) => {
  const served = await serveFvtrace();
  web = served;
  await page.goto(web.url);
  await card(page, "C2").waitFor();
  const { file } = await record(served);
  await page.route("**/api/answer", async (route) => {
    const response = await route.fetch();
    // The record leaves between the refusal and the request for the facts as recorded.
    if (response.status() === 400) await rm(file);
    await route.fulfill({ response });
  });
  await page.evaluate(() => {
    location.hash = "whatif=O2%3Dassumed";
  });
  await expect(page.locator("#analysis-title")).toHaveText("This analysis cannot be shown");
  await expect(page.locator("body")).not.toHaveAttribute("aria-busy");
  await expect(page.locator("#error")).toHaveText(
    "This project has no claims and facts on record yet. To start, run fvtrace init in the project folder.",
  );
});

test("a changed record found by an older request leaves the newer action its answer", async ({
  page,
}) => {
  const served = await serveFvtrace();
  web = served;
  await page.goto(web.url);
  await card(page, "C3").waitFor();
  /** @type {(() => void) | undefined} */
  let act;
  const action = page.waitForRequest((r) => (r.postData() ?? "").includes('"action"'));
  await page.route("**/api/answer", async (route) => {
    const body = route.request().postData() ?? "";
    if (body.includes('"action"'))
      await new Promise((resolve) => {
        act = () => resolve(undefined);
      });
    else if (body.includes('"details":"experiment:E3"') && !act) {
      const response = await route.fetch();
      expect(response.status()).toBe(409);
      await page
        .locator("#inspector")
        .getByRole("button", { name: "Suppose it succeeds", exact: true })
        .click();
      await action;
      return route.fulfill({ response });
    }
    return route.continue();
  });
  const { trace, write } = await record(served);
  Object.assign(trace, { analysis: { id: "A", title: "Updated study", summary: "New." } });
  await write();
  await page.locator('[data-key="experiment:E3"]').click();
  await expect.poll(() => act !== undefined).toBe(true);
  // Two frames: the older answer (the record changed) reaches the page first.
  await page.evaluate(
    () => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))),
  );
  act?.();
  await expect(page.locator("#scenario-text")).toContainText("suppose M1 is verified");
  await expect(page.locator("#analysis-title")).toHaveText("Updated study");
});

test("the find route puts the id as typed first", async ({ page }) => {
  // 32 ids that differ in letter case alone, the lower-case one last (kernel.md D-id).
  const ids = Array.from({ length: 32 }, (_, i) =>
    ["a", "b", "c", "d", "e"].map((c, bit) => (i & (1 << bit) ? c : c.toUpperCase())).join(""),
  );
  web = await serveFvtrace("synthetic", (t) => {
    const facts = t["facts"];
    if (Array.isArray(facts))
      facts.push(
        ...ids.map((id) => ({
          id,
          subject: "S",
          kind: "statistical",
          text: "A fact.",
          status: "open",
          route: "lean",
        })),
      );
  });
  await page.goto(web.url);
  await card(page, "C1").waitFor();
  await page.locator("#find").fill("abcde");
  await expect(page.locator("#find-count")).toHaveText("32 matches. Showing the first 20.");
  await expect(page.locator(".find-id").first()).toHaveText("abcde");
  await page.locator("#find").press("Enter");
  await expect(page.locator("#inspector .reference")).toHaveText("Fact abcde / Statistics");
});

test("open matches follow the question and the record on screen", async ({ page }) => {
  const served = await serveFvtrace("synthetic", (t) => {
    const questions = t["questions"];
    if (Array.isArray(questions))
      questions.push({ id: "Q2", title: "New cohort", text: "Does the new cohort show it?" });
    item(t, "claims", "C3")["question"] = "Q2";
  });
  web = served;
  await page.goto(web.url);
  await card(page, "C1").waitFor();
  await page.locator("#find").fill("C3");
  await expect(page.locator("#find-results")).toContainText("In another question: New cohort");
  const tab = page.locator('[data-key="question:Q2"]');
  await tab.press("Enter");
  await expect(card(page, "C3")).toBeVisible();
  await expect(tab).toBeFocused();
  await expect(page.locator("#find-results")).not.toContainText("In another question");
  const { trace, write } = await record(served);
  item(trace, "claims", "C3")["headline"] = "Revised claim.";
  await write();
  await card(page, "C3").locator(".tag-id .ref").click();
  await expect(card(page, "C3").locator(".sentence")).toHaveText("Revised claim.");
  await expect(page.locator(".find-text")).toHaveText("Revised claim.");
});

test("an experiment that Find or a link names shows in its list", async ({ page }) => {
  web = await serveFvtrace("synthetic", (t) => {
    const experiments = t["experiments"];
    const e3 = item(t, "experiments", "E3");
    if (Array.isArray(experiments))
      experiments.push(
        ...Array.from({ length: 300 }, (_, i) => ({ ...e3, id: `Z${String(i).padStart(3, "0")}` })),
      );
  });
  await page.goto(`${web.url}&filter=dry`);
  await card(page, "C1").waitFor();
  const selected = page.locator("#experiment-list .experiment-row.selected .experiment-meta .ref");
  await page.locator("#find").fill("E3");
  await page.locator("#find").press("Enter");
  await expect(selected).toHaveText("E3");
  await expect(selected).toBeFocused();
  await expect(page.locator('[data-filter="all"]')).toHaveAttribute("aria-pressed", "true");
  expect(new URL(page.url()).hash).not.toContain("filter=");
  // A link to the last of 300: its row stands in the list from the first view on.
  await page.goto("about:blank");
  await page.goto(`${web.url}&select=experiment%3AZ299`);
  await expect(selected).toHaveText("Z299");
});

test("details that arrive leave the keyboard focus on its item", async ({ page }) => {
  web = await serveScale("deep", 300);
  await page.goto(web.url);
  await card(page, "C0").waitFor();
  /** @type {(() => void) | undefined} */
  let release;
  await atDetails(
    page,
    "claim:C0",
    () =>
      new Promise((resolve) => {
        release = () => resolve(undefined);
      }),
  );
  await card(page, "C0").locator(".tag-id .ref").click();
  await expect(page.locator("#inspector")).toHaveAttribute("data-details", "pending");
  // Keyboard into the summary's long list: past the 40 rows that a new list starts with.
  const refs = page.locator('#inspector [data-key^="ref:fact:"]');
  const late = page.locator('#inspector [data-key="ref:fact:F55"]').first();
  await expect
    .poll(async () => {
      await refs.last().focus();
      return late.count();
    })
    .toBe(1);
  await late.focus();
  release?.();
  await expect(page.locator("#inspector")).toHaveAttribute("data-details", "ready");
  await expect(late).toBeFocused();
});

test("a control keeps the keyboard focus when a new group of claims moves its card", async ({
  page,
}) => {
  const served = await serveFvtrace();
  web = served;
  await page.goto(web.url);
  const button = card(page, "C1").locator('[data-key="claim:C1"]').first();
  await button.focus();
  await expect(button).toBeFocused();
  // C2 becomes an overlooked claim: its group joins the board, and every group is placed anew.
  const { trace, write } = await record(served);
  item(trace, "claims", "C2")["latent"] = true;
  await write();
  await page.evaluate(() => {
    location.hash = "whatif=O2%3Dchecked";
  });
  await expect(page.locator("#scenario-text")).toContainText("suppose O2");
  await expect(page.locator("#board .group")).toHaveCount(3);
  await expect(button).toBeFocused();
});

test("140,000 children draw, more than one call takes; 200 questions scroll in their own bar", async ({
  page,
}) => {
  web = await serveFvtrace("synthetic", (t) => {
    const questions = t["questions"];
    if (Array.isArray(questions))
      for (let i = 0; i < 200; i++) questions.push({ id: `A${i}`, title: "T", text: "T?" });
  });
  await page.goto(web.url);
  await card(page, "C1").waitFor();
  /** @type {unknown} */
  const drawn =
    await page.evaluate(`import(new URL("dom.js", location.href)).then(({ fill, h }) => {
    const items = Array(140000).fill("T");
    const el = h("div", {}, items);
    const made = el.childNodes.length;
    fill(el, items);
    return [made, el.childNodes.length];
  })`);
  expect(drawn).toEqual([140_000, 140_000]);
  // The question bar scrolls on its own: the board stays near the top of the page.
  const top = await page
    .locator("#board")
    .evaluate((el) => el.getBoundingClientRect().top + scrollY);
  expect(top).toBeLessThan(1600);
});

test("a page that cannot show an answer says so, and does not blame the server", async ({
  page,
}) => {
  web = await serveFvtrace();
  await page.goto(web.url);
  await card(page, "C2").waitFor();
  await page.locator("#scenario-text").evaluate((el) => {
    el.replaceChildren = () => {
      throw new RangeError("planted");
    };
  });
  await page.locator('[data-key="switch:C2:O2"]').click();
  await expect(page.locator("#error")).toHaveText(
    "This page cannot show the server's answer (RangeError: planted). Reload the page.",
  );
});

test("a long list's end line takes a whole row, and leaves once every item shows", async ({
  page,
}) => {
  web = await serveScale("deep", 3000);
  await page.goto(web.url);
  const list = card(page, "C0").locator(".conditions-list").first();
  await expect(list.locator(".lazy-end").last()).toBeVisible();
  // One or two lines of text across the row, not a word per line in the symbols' column.
  const height = await list
    .locator(".lazy-end")
    .last()
    .evaluate((el) => el.getBoundingClientRect().height);
  expect(height).toBeLessThan(60);
  await web.close();
  // 61 open facts: past the 40 that a new list starts with. How many more mount at once is a matter
  // of the host's speed (one timed step), and the end can then lie beyond the mounting margin, where
  // the list waits for its reader: scroll to the last row until every one shows.
  web = await serveScale("deep", 120);
  await page.goto(web.url);
  const rows = list.locator("li:not(.lazy-end)");
  await expect
    .poll(
      async () => {
        await rows.last().scrollIntoViewIfNeeded();
        return rows.count();
      },
      { timeout: 60_000 },
    )
    .toBe(61);
  const heights = await page
    .locator(".lazy-end[hidden]")
    .evaluateAll((ends) => ends.map((el) => el.getBoundingClientRect().height));
  expect(heights.length).toBeGreaterThan(0);
  expect(heights.filter((h) => h > 0)).toEqual([]);
});

test("a fact's long lists of causes and the page's replay line mount as they come near", async ({
  page,
}) => {
  // 80 verified facts each exclude V, and each one's last check failed.
  web = await serveFvtrace("synthetic", (t) => {
    const evidence = {
      summary: "A checker receipt.",
      artifacts: [{ path: "proofs/Contrast.lean" }],
      verifier: "Checker",
      statement: "It holds.",
    };
    const failed = {
      ...evidence,
      replay: { command: ["true"], failed: { date: "2026-10-31", reason: "exit 1" } },
    };
    const facts = t["facts"];
    if (!Array.isArray(facts)) return;
    const checked = {
      subject: "S",
      status: "checked",
      route: "runtime-checker",
      text: "It holds.",
      evidence,
    };
    facts.push({
      id: "V",
      subject: "S",
      kind: "statistical",
      text: "V.",
      status: "open",
      route: "lean",
    });
    /** @type {unknown[]} */
    const exclusions = [];
    t["exclusions"] = exclusions;
    for (let i = 0; i < 80; i++) {
      facts.push({ ...checked, id: `W${i}`, kind: "statistical", evidence: failed });
      exclusions.push({ ...checked, id: `X${i}`, between: [`W${i}`, "V"] });
    }
    delete t["review"];
  });
  // On a phone the details lie far below the first view.
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto(`${web.url}&select=fact%3AV`);
  await expect(page.locator('#replays [role="listitem"]').first()).toHaveAttribute(
    "aria-setsize",
    "80",
  );
  const inspector = page.locator("#inspector");
  await expect(inspector).toContainText(
    "Violated because W0 is verified and exclusion X0 rules out both. W1 is verified",
  );
  const causes = inspector.locator('[data-key^="ref:fact:W"]');
  await expect(causes).toHaveCount(40);
  await expect(inspector).toContainText("Showing 40 of 80 reasons. More appear as you scroll.");
  await expect
    .poll(async () => {
      await causes.last().focus();
      return causes.count();
    })
    .toBe(80);
});
