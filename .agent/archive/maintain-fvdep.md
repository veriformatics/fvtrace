# MAINTAIN — fvdep in fvTrace (closed)

> `fvdep` recently finished its IMPLEMENT phase. Is that relevant at all for this project? I'd been wondering if there are dependencies in here that can now be replaced with that from `fvdep`? If I am understanding the intent of `fvdep` correctly.

Session 2026-12-24. fvdep read + run as an outside user: a network clone at 023521bd, its tool built on vflab (424 s, Lean 4.35.0 beside this repository's 4.37.0).

fvdep = specifications (Lean functions) + a checker for an implementation's proof + profiles that state how a real package deviates from a specification: no replacement packages. Operations on its list that day: `base64.{encode,decode,encode_url,decode_url}`, `semver.{parse,compare}`, `regexp.escape`, all 1.0.0; profiles: CPython + crates `base64`, npm `base64-js`, `semver` 7.7.3 + 7.8.6, `escape-string-regexp`.

| what fvTrace uses | fvdep | ruling |
|---|---|---|
| its own base64 encoder (`Fvtrace/Export.lean`: the CSP hashes of an exported page; tested, unproved) | `base64.encode@1.0.0` | replaced: the specification itself runs, vendored by digest |
| 103 npm packages (dev toolchain, `fvdep scan .`) | 1 conditional: `semver@7.8.6`, 3 of 53 operations | stays: transitive through `html-validate`, whose one call = `semver.satisfies` (`compatibilityCheckImpl`), outside the profile |
| CPython `base64.b64encode` (`FvtraceWasm/Build.lean` `compress`, the page engine) | profile `cpython:base64@3.14` 1.0.0: `b64encode` = the contract, no deviation | stays: the same step needs Python's `gzip`, and Emscripten needs Python |
| browser `atob` (`web/engine.js`), Node `Buffer` (tests) | none | stays |
| HACL* SHA-256, the Lean toolchain + runtime, Emscripten, the JSON codec, the scanners, Playwright | none | stays; JSON = a deferred row |

Routes weighed for the encoder:
- An encoder of fvTrace's own + its proof under `fvdep check` (tried: `PROVEN base64.encode@1.0.0 Fvtrace.Base64.encode`; check 98 s cold, about 30 s for a refused proof; `fvdep status` 0.3 s names an edited source as stale) → per fresh gate host a second Lean toolchain (3 GB) + the 424 s tool build, and a verdict over another Lean release than the one that builds the binary. The same proof passes unchanged under Lean 4.37.0 (axioms `propext`, `Classical.choice`, `Quot.sound`).
- The specification itself, vendored (taken): the implementation = the contract by definition, compiled by this toolchain, no second tool; its input = the 32 bytes of a digest, so its speed + its non-tail recursion do not matter.
- fvdep as a Lake package: the gate's no-package rule (`audit`) stands for two files.

Pin = fvdep 65665526 (main, 2026-12-17: past the 7-day age); both files byte-equal at 023521bd.
reviewer-1 (astra; the first form of this commit): 6 findings, 0 blockers. The script read an empty or misshapen feed as "no notice", took a linked file + a file named by a line feed for nothing, and removed the old files before the new ones stood; two probe feeds were no valid fvdep documents; `deps.md` said that the gate's kernels check the specification. All six confirmed + fixed. Its register: `pnpm audit` without output reads as clean (older; a deferred row).
Red on the way: the first full gate on vflab, stage `e2e` = `gate`: a test waited without scrolling for rows that a slow host leaves to the reader's scroll (`.agent/contracts/units.md`), nothing of this change in it; CI green on the same tree → fixed in a commit of its own.
Advisor (one call, on the first route): keep the per-commit gate free of `fvdep check`, defer or ask → its blockers (toolchain, pin age, churn, placement) do not arise on the taken route.
