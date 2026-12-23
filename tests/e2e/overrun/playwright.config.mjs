// The run that `cleanup.spec.js` starts: one test that runs out of time while its server is up.
import { defineConfig } from "@playwright/test";

export default defineConfig({ testDir: ".", testMatch: "overrun.js", reporter: "line" });
