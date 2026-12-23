// Closes the run as every suite closes (ops.md): its three slowest tests. A run is green only when
// every test it selected ran, so a skipped one fails it.
/** @typedef {import("@playwright/test/reporter").Reporter} Reporter */
/** @implements {Reporter} */
export default class Slowest {
  /** @type {{ title: string, ms: number }[]} */
  ran = [];
  skipped = 0;

  /** @param {import("@playwright/test/reporter").TestCase} test
   * @param {import("@playwright/test/reporter").TestResult} result */
  onTestEnd(test, result) {
    if (result.status === "skipped") this.skipped++;
    else this.ran.push({ title: test.title, ms: result.duration });
  }

  /** @returns {Promise<{ status: "failed" }> | undefined} */
  onEnd() {
    const slow = this.ran.toSorted((a, b) => b.ms - a.ms).slice(0, 3);
    const names = slow.map((t) => `${t.title} ${(t.ms / 1000).toFixed(1)} s`);
    process.stdout.write(`\nslowest: ${names.join(", ")}\n`);
    if (this.skipped === 0) return undefined;
    process.stdout.write(`${this.skipped} skipped: every test runs\n`);
    return Promise.resolve({ status: "failed" });
  }

  printsToStdio() {
    return false;
  }
}
