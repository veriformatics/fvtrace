# reviewer-1: closing re-review 78760cd..f3ae2e5

| check | verdict | finding ids |
|---|---|---|
| S1 fast gate scanner origin + probe | finding | F5 |
| S2 4.37.1 release age | pass | |
| S3 warning policy | pass | |
| S4 shape header | pass | |
| S5 missing replay + notice | pass | |
| S6 Windows late child | pass | |
| S7 delta lenses | finding | F5 |

## Findings

F5 major · tools/fast-gate.sh:17–19, tools/gate.sh:64–65, tools/gate-probe.sh:1009. The fast gate now correctly ends red on a missing local scanner. It still RUNS the host's scanners. stage records a failure but returns 0, then 'together_start $TOGETHER secrets shell' is unconditional. tools_local's diagnostic does not stop the PATH calls in secrets (both betterleaks calls) and shell. S1 explicitly requires never to run either stage with a scanner resolved outside .tools/bin. The new probe genuinely detects the missing local shellcheck: on the old gate it failed 'DID NOT FIRE (rc=0)', and on the new gate it fired. However, 'for name in $(stage_names); do [[ $name == tools ]] || eval' replaces both scanner stages with no-ops, so the probe cannot determine whether the forbidden launches occurred. Require project-local scanner paths in both stages (including xargs), or do not schedule these stages on tools failure. Keep the scanner stages live in the probe and check that neither host stub writes a marker.

Red witness at f3ae2e51953a6850fcff637727daa6fe91517903, Linux vflab, detached checkout, isolated no-install fetch and external stub scanners, real stage functions + target file list, unrelated checks stubbed. Command from isolated checkout: bash .scratch/vflab-run.sh "$(cat .scratch/closing-review/fast-scanner-launch.sh)". rc 1, relevant output:

    tools rc=1 0.0s
    secrets rc=0 0.0s
    shell rc=0 0.0s
    FAILED: tools
    fast-gate rc=1 0.4s
    ran betterleaks dir
    ran betterleaks git
    ran shellcheck --
    FAIL: host scanners ran despite tools failure

## Register (outside this delta)

Tests/Harness.lean:60–61 'Lean quotes' / 'every argument, and cmd.exe misreads a quoted' predates this change. Lean 4.37 routes argv through libuv: v1.53.0 src/win/process.c:454–466 quotes empty arguments but leaves /c unquoted. The existing fixture comments about 'no shell on any OS' remain accurate for fvtrace's direct invocation of the fixture binary; they should not be read as applying to its new internal Windows child launcher. Nonblocking cleanup during F5: tools/gate-probe.sh:995–996's side-by-side comment belongs directly before probe_together, not probe_fast_tools.

## Evidence and limits

S2 GitHub release API published_at 2026-12-17T13:52:55Z; trigger 2026-12-24 13:53 UTC = seven days + 5 seconds. S3 current contract + rule + Build.link agree: ordinary non-coloured wasm-ld warning lines have 'warning: ', with no exceptions. On vflab lake build Fvtrace.Replay Tests.Wasm succeeded; Tests.Wasm.pureTests 66/66; both former warnings + a third retained in order and continuation/cache:INFO lines excluded. No live engine relink or claim about forced colour output. S4 header now exempts invalid; scale-shapes.test.mjs passed on vflab.

S5 Replay.run:63–67 has one spawn with setsid=true regardless of timeout, and catches errors before hashing or waiting. vflab Lean 4.37.0 direct IO.Process.spawn on a missing program threw with setsid=false and true; Replay.run with none and some 1 each printed 'cannot start: no such file or directory (error code: 2)' and both pinChange and verifyChange yielded 'cannot start'. Non-archive text search: no remaining old exception/reap claim, Tests/Notices.lean:117's exit 255 is a legitimate explicit exit status. Lean v4.37.0 src/runtime/uv/process.cpp:237–252, 377–394 returns a spawn error for uv_spawn failure; shell retry only for ENOEXEC. libuv v1.53.0 src/unix/process.c:782–845, 955–1030, 1097–1147 propagates posix_spawn errors or the fork error-pipe result; src/win/process.c:1024–1032 and 1132–1145 return lookup/CreateProcess failures. Lean Init/System/IO.lean:1543–1551,1559–1561 confirms the missing-command and repeated-wait behavior.

S6 The assertion block is byte-identical (late:300, expected late + newline under --timeout 30). From source, the fixture waits only for cmd /d /c start /b with an empty title, not the delayed writer (/wait absent); stdout inherited, stderr null. libuv's JOB_OBJECT_LIMIT_SILENT_BREAKAWAY_OK + KILL_ON_JOB_CLOSE apply to the explicitly assigned cmd, not its child (win/process.c:69–96,1147–1167; MicrosoftDocs windows-commands/start.md:39–40). This is a timed witness, not a proof of exit order under all scheduling. No Windows/macOS run, CI, full suite, or full gate repeated; the cross-platform conclusions are source review. Git diff --check rc 0. Detached worktree removed, red test retained.

reviewer-1-DONE-2
