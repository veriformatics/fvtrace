import assert from "node:assert/strict";
import { chmodSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { serve } from "../serve-link.mjs";

void test("a link that arrives in two pieces is read whole", async () => {
  const dir = mkdtempSync(join(tmpdir(), "serve-link-"));
  const go = join(dir, "go");
  const stub = join(dir, "fvtrace");
  // The second piece leaves once the first has been read.
  writeFileSync(
    stub,
    `#!/usr/bin/env bash
printf 'Open http://fvtrace.localhost:8'
until [[ -f ${JSON.stringify(go)} ]]; do sleep 0.01; done
printf '718/#token=sample\\n'
sleep 30
`,
  );
  chmodSync(stub, 0o755);
  const s = serve(stub, [], {});
  s.server.stdout.once("data", () => writeFileSync(go, ""));
  try {
    assert.equal(await s.link, "http://fvtrace.localhost:8718/#token=sample");
  } finally {
    await s.stop();
    rmSync(dir, { recursive: true, force: true });
  }
});
