# MAINTAIN — deferred rows, ninth sweep

> "Work every `.agent/deferred.md` row in rank order until none remains that you can fund." (the queue body, its `Met when`: every row closed by its acceptance check in its own commit, recorded as blocked on the user with what it still owes, waiting on its unmet re-open trigger, or routed, and the full gate command passing on a clean working tree at the closing commit)

| row | commit | CI gate | outcome |
|---|---|---|---|
| Windows image without `unzip` (`main` red) | 4e3000a | 51227534128 | closed: a `.zip` unpacks through Python; probe `fetch_zip` |
| ShellCheck 0.12.0 | baa7b9d | 51231977423 | closed: 0.12.0 pinned in `tools/tools.lock`, its four findings fixed, `shell` after `tools` |
| `vendor` under a non-C locale | 0d68fad | 51233560740 | closed: `LC_ALL=C` for both `comm` callers |
| phone e2e on a slow host | bb747a7 | 51235763251 | closed: `mountAll` before each view is measured, the test under 6× CPU throttling |
| scale GUI rows `questions` + `invalid` | 3974ae3 | 51241932336 | closed: a shape's own questions replace `Q`; `no-board.txt` |
| libuv headers (trigger met: Lean 4.37.0 names v1.53.0) | 92a8cd9 | 51246447282 + fuzz 51246447196 | closed with the Lean 4.37.0 upgrade: runtime patch, one proof, 12 statement replays re-pinned, six kernels accept |
| replay of a missing program (a find of the upgrade) | 75b3b00 | 51250296002 | closed: always `cannot start` under 4.37; contract + both tests demand it |
| review fixes | 597885b | 51261313021 | F1–F5 fixed; probe `fast_tools` |
| Lean 4.37.1 (a find: the 7-day release age) | — | — | waits: 2026-12-24 13:53 UTC |
| fvapi client | — | — | waits: fvapi ships no stable contract yet |
| nixbox clamp | — | — | waits: the guard's first logged clamp; owed to the user: charger, cable + socket check, a second Dell barrel charger where at hand, a Japanese mains cord in place of the travel adapter, the box's input rating |
| close | this commit | its ci-gate | reviewer-1 (`maintain-deferred-9/reviewer-1.md`, 4a74a63..78760cd): R1 R3–R7 pass, F1 (major) + F2–F4 (minor), each confirmed by MAIN's own run; re-review of the fixes + the commits after its target (`reviewer-1-rereview.md`): S2–S6 pass, F5 (major: a red `tools` still let `secrets` + `shell` run the host's scanner) → fixed in the same commit, red + green by MAIN |

Lean 4.37 on Windows: a spawned program's own children end with it (libuv job object) → the replay test's fixture leaves its late child through `cmd /c start /b`; fvtrace's own spawns hold (a replay waits for its verifier + both pipes, `serve` outlives its browser opener).
Reds on the way, each classified: scale (a lint error in the unit's own test) + Lean 4.37.0 (the Windows fixture) = `product`; macOS arm64 without a runner within 15 min = `flake` (GitHub capacity, no incident posted).
Considered, left alone: con-leche + con-ron as mandatory kernels in `tools/trust.sh` (both accept under 4.36 + 4.37; the "may decline, never reject" policy stays, four other kernels required).
Checked, kept: `Store.isLink` + `removeTree` go through real paths, since Lean 4.37's `symlinkMetadata` still follows links on Windows (io.cpp: `lean_io_metadata` under `LEAN_WINDOWS`).
Host: nixbox's system journal keeps about 8 days, so the guard's lines before 12-22 01:36 UTC are gone (row text).
Rules upkeep: every rules file re-read; ops.md (each scanner stage holds its pin, `shell` pinned), fast.md (`no-board.txt`, `scale-page.mjs` in its paths), wasm.md (no accepted linker warning, the runtime patch's hunks, no version stamp on Lean's CI), lean.md (4.37 String API, the ctorIdx exception without its version), release.md (libuv 1.53.0) changed; ci, deps, examples, renovate, server, testing, web current.
