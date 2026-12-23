// Never reaches its `finally`: the time limit ends it while `fvtrace serve` runs.
import { test } from "@playwright/test";
import { serveFvtrace } from "../fvtrace-server.js";

test("runs out of time with its server up", async () => {
  test.setTimeout(90_000);
  const web = await serveFvtrace();
  try {
    process.stdout.write(
      `\nleft open: ${JSON.stringify({ url: web.url, project: web.project })}\n`,
    );
    test.setTimeout(1);
    await new Promise(() => {});
  } finally {
    await web.close();
  }
});
