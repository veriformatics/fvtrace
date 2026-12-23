# reviewer-1: closing diff

| check | verdict | finding ids |
|---|---|---|
| R1 zip unpack (4e3000a) | pass | |
| R2 ShellCheck pin (baa7b9d) | finding | F1 |
| R3 vendor + leftovers locale (0d68fad) | pass | |
| R4 phone e2e (bb747a7) | pass | |
| R5 scale shapes (3974ae3) | pass | |
| R6 Lean 4.37 runtime patch + pins | pass | |
| R7 Lean 4.37 proof edit + re-pinned statements | pass | |
| R8 texts vs code | finding | F1, F3, F4 |
| R9 lenses over the whole diff | finding | F1, F3 |
| R10 deferred rows | finding | F2 |

## Findings

F1 major · tools/fast-gate.sh:16 $TOGETHER + tools/gate.sh:487. Exact bytes: 'together_start $TOGETHER secrets shell', 'shellcheck -- "${files[@]}"'. Full gate and --shard checks schedule tools (including tools_local) then shell once. Fast gate schedules shell once but skips tools, so a missing pin on an older bootstrapped checkout silently resolves via PATH to a host shellcheck. This violates the R2 missing-pin clause and the pinned-scanner claim in tools/gate.sh:477 'Every shell script under the pinned ShellCheck'. Require the pin in the shared shell stage, or fetch/check it before scheduling. Red on 78760cdf2e1da22b43b7d528e560d1ee5b8a64e0 in an isolated checkout on vflab (real script list, stub unrelated stages, host scanner succeeds, local missing): bash .scratch/vflab-run.sh "$(cat .scratch/closing-review/missing-scanner.sh)" → rc 1: 'shell (pinned) rc=0', 'external shellcheck stub ran; argv entries 32', 'shell rc=0 0.0s', 'skipped: tools trust c-analyze vendor e2e audit workflows', 'fast-gate rc=0 0.1s', 'FAIL: fast gate accepted missing local shellcheck'. No scanner anywhere → shell rc 127 as expected.

F2 minor · .agent/deferred.md:5 'Trigger: 2026-12-24 13:52 UTC.' At the start of that minute, the release has 55 s still to wait. .claude/rules/deps.md requires 'at least 7 days after its publication'; GitHub https://api.github.com/repos/leanprover/lean4/releases/tags/v4.37.1 published_at '2026-12-17T13:52:55Z' + 7 days = 2026-12-24T13:52:55Z. Use that or 13:53 UTC. Its linked notes at https://lean-lang.org/doc/reference/latest/releases/v4.37.1/ say 'This point release fixes a crash when running Lean in Linux virtual machines on Apple M4 hosts (#17227) by updating the bundled OpenSSL from 4.1.0 to 4.1.1.' No other release-note claim issue. All three rows have testable criteria and the other two have concrete conditional triggers; no live fvapi or charger check.

F3 minor · .agent/contracts/kernel.md:156 "Init declares them without the runtime's world token" and FvtraceWasm/Build.lean:301 'world token the runtime takes;' went stale on 4.37.0. https://github.com/leanprover/lean4/blob/v4.37.0/src/runtime/io.cpp#L1323 and :1378 define lean_io_create_tempfile() + lean_io_create_tempdir() (4.36.0: lean_object * /* w */). The stage0 Init/System/IO.c declarations at 752/754 also have no arguments. Build.lean:303–304, .claude/rules/wasm.md:27 and Tests/Wasm.lean:175–183 preserve two unnecessary exception cases. Remove them and reject a planted old mismatch. This concerns the warning policy, not a needed runtime hunk.

F4 minor · tools/probes/scale-shapes.test.mjs:1 "Every generated shape's page opens on a board" is false for invalid (tools/scale.mjs:508; tools/scale.sh:260; web/app.js:596–598). The probe checks that every first question holds a claim in the data, including invalid; only board-bearing shapes can offer it for clicks.

## Register (outside the check set)

None.

## Evidence and limits

Target 4a74a63..78760cdf2e1da22b43b7d528e560d1ee5b8a64e0, git diff --check rc 0. Vflab, reviewer-only detached worktree: old fetch-tools.sh and new fetch_zip probe → inner rc 127 'line 76: unzip: command not found', probe rc 1, target rc 0. Windows elan-init release hash + CRC checked, single elan-init.exe, install -m 0755 retained. All four ShellCheck release assets match GitHub. en_US.UTF-8 uutils 0.10.0 vendor --verify rc 0; both vendor plants fired, in-memory mixed-name leftovers clean + planted case passed. Both comm consumers use C; no shell join pair. Phone list step and sentinel behavior, details and text render order reviewed in source, not re-throttled. Compared all 13 shapes at n=40 by cmp; only questions differs (delete Q only); invalid alone writes no-board.txt. On vflab scale-shapes.test.mjs passed. No full timing run or GUI rerun. No windows/macOS CI, release or main run repeated or queried. Zip command in tools/release.sh:143 uses the same Python module, not the -I flag; commit 4e3000a shorthand should not be read as claiming identical flags.

R6 GitHub tag source snapshots incl. src/runtime, src/include, src/util, src/CMakeLists.txt + libuv headers: both target digests and tag commits checked, libuv GIT_TAG v1.53.0, both notices unchanged and in tools/release/libuv.txt. All six hunk contexts fit. Single-thread std::adopt_lock_t, getentropy → __wasi_random_get with 256-byte limit, rename ENOSYS branch and libuv stub verified; reviewed changed initialization, scalar, string, task and non-GMP paths for wasm32 (no compiled call graph or Emscripten relink). No independent native symbol check, full gate, trust kernels or claim of historical run counts; commit reports are not reruns. Initial oversized source captures recovered complete from tool output files; Emscripten version tag resolved without v after 404. No unsolved access issue.

R7 lake build Fvtrace.Proofs.Index passed under 4.37.0. Spec and TrustMain source hashes unchanged across revisions; regenerated fingerprints by importing only Fvtrace.Spec in the same statement printer under both versions. All 24 output digests match; after ignoring hygiene counters, 12 claim lines unchanged, P12 header only, remaining union 9→8 unique lines: mustVerifyAt inlined termination proof, lowerBound/upperBound simplified proof types, scan removes acc in termination helper, Artifact.pathSafe BEq Char instance change. All 52 changed JSON leaves permitted, 59 receipts over 22 files checked by sha256sum. No reviewer worktree, build or background process left. Only the red test at .scratch/closing-review/missing-scanner.sh is retained; reviewer protocol prohibits me from writing the .md report. This message is the complete report for you to persist.
