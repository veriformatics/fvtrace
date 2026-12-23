// Every server + temporary folder that a test makes is gone once the test closes it, and with the
// worker's exit when the test ran out of time (server.md e2e).
import { spawn } from "node:child_process";
import { once } from "node:events";
import { existsSync } from "node:fs";
import { connect } from "node:net";
import { dirname, join } from "node:path";
import { test, expect } from "@playwright/test";
import { isRecord, serveFvtrace } from "./fvtrace-server.js";

const root = join(import.meta.dirname, "..", "..");

/** Whether something listens at the server's address. @param {string} url @returns {Promise<boolean>} */
const answers = (url) =>
  new Promise((resolve) => {
    const socket = connect(Number(new URL(url).port), "127.0.0.1");
    socket.on("connect", () => {
      socket.destroy();
      resolve(true);
    });
    socket.on("error", () => resolve(false));
  });

test("a closed server leaves no listener and no folder", async () => {
  const web = await serveFvtrace();
  const folder = dirname(web.project);
  expect([await answers(web.url), existsSync(folder)]).toEqual([true, true]);
  await web.close();
  expect([await answers(web.url), existsSync(folder)]).toEqual([false, false]);
});

test("a test that runs out of time leaves no listener and no folder", async () => {
  const cli = join(root, "node_modules", "@playwright", "test", "cli.js");
  const config = join(import.meta.dirname, "overrun", "playwright.config.mjs");
  const run = spawn(process.execPath, [cli, "test", "--config", config], {
    cwd: root,
    stdio: ["ignore", "pipe", "inherit"],
  });
  let out = "";
  run.stdout.on("data", (/** @type {Buffer} */ chunk) => {
    out += chunk.toString();
  });
  await once(run, "close");
  expect(run.exitCode).toBe(1);
  expect(out).toContain("Test timeout of 1ms");
  /** @type {unknown} */
  const left = JSON.parse(/^left open: (.+)$/m.exec(out)?.[1] ?? "null");
  if (!isRecord(left)) throw new Error(`no server started: ${out}`);
  const { url, project } = left;
  if (typeof url !== "string" || typeof project !== "string") throw new Error(out);
  // The server ends on its own signal, a moment after the worker that sent it.
  await expect.poll(() => answers(url), { timeout: 60_000 }).toBe(false);
  expect(existsSync(dirname(project))).toBe(false);
});
