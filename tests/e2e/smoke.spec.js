import { test, expect } from "@playwright/test";
import { AxeBuilder } from "@axe-core/playwright";
import { serveFvtrace } from "./fvtrace-server.js";

/** @param {import("@playwright/test").Page} page */
async function axeIds(page) {
  const result = await new AxeBuilder({ page }).analyze();
  return result.violations.map(
    (v) => `${v.id}: ${v.nodes.map((n) => n.target.join(" ")).join(", ")}`,
  );
}

test("the GUI loads through fvtrace serve without errors and passes axe", async ({ page }) => {
  // The full-page axe passes outrun the default on a loaded host (97 s at load about 2.6×, measured
  // with six passes; five run now).
  test.setTimeout(300_000);
  const web = await serveFvtrace();
  /** @type {string[]} */
  const errors = [];
  page.on("console", (msg) => {
    if (msg.type() === "error") errors.push(msg.text());
  });
  page.on("pageerror", (err) => errors.push(err.message));
  try {
    await page.goto(web.url);
    expect(page.url()).toBe(`${web.base}/`);
    await expect(page).toHaveTitle("fvTrace");
    await expect(page.locator("#scenario-text")).toContainText("Showing the facts as recorded.");
    await page.locator("article.circuit").first().waitFor();
    // The page keeps the run's token in its origin's storage and sends it as a header.
    const evaluation = await page.evaluate(async () => {
      const token = localStorage.getItem("fvtrace-token") ?? "";
      const res = await fetch("/api/answer", {
        method: "POST",
        headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
        body: JSON.stringify({ whatif: "" }),
      });
      /** @type {unknown} */
      const body = await res.json();
      return { status: res.status, body };
    });
    expect(evaluation.status).toBe(200);
    expect(evaluation.body).toMatchObject({ schema: "fvtrace.evaluation/2", mode: "recorded" });
    expect(await axeIds(page)).toEqual([]);
    await page.getByRole("button", { name: "Suppose O2 checked" }).first().click();
    await expect(page.locator("#scenario-text")).toContainText("Showing a what-if");
    expect(await axeIds(page)).toEqual([]);
    await page.getByRole("button", { name: "Text", exact: true }).click();
    expect(await axeIds(page)).toEqual([]);
    await page.locator("#tour-start").click();
    await expect(page.getByRole("dialog")).toBeVisible();
    expect(await axeIds(page)).toEqual([]);
    await page.keyboard.press("Escape");
    await page.setViewportSize({ width: 390, height: 844 });
    expect(await axeIds(page)).toEqual([]);
    expect(errors).toEqual([]);
  } finally {
    await web.close();
  }
});

test("a page opened without the token link shows no claims", async ({ page }) => {
  const web = await serveFvtrace();
  try {
    await page.goto(`${web.base}/`);
    await expect(page.locator("#error")).toHaveText(
      "This page has no access to the claims. Use the link that fvtrace serve prints, or run " +
        "fvtrace serve again.",
    );
    await expect(page.locator("article.circuit")).toHaveCount(0);
  } finally {
    await web.close();
  }
});
