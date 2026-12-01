| row | fix | acceptance (the finding closed) | verdict | evidence |
|---|---|---|---|---|
| R1 | fetch retry: tools/fetch-tools.sh loop + probe fetch_retry (503 + Retry-After) | your finding R1 no longer reproduces + no new defect in the fix's own lines | pass | Original retry witness: exactly three GETs, 1 s and 2 s sleeps (no 6000 s sleep); bad digest refused after one GET. |
| R2 | lean-env ordering + c-analyze/fuzz guards + probe lean_version | your finding R2 no longer reproduces + no new defect in the fix's own lines | pass | Original pin witness: c-analyze and fuzz build rc 1 on 9.9.9; local elan first and source twice unchanged. Probe 5/5. |
| R5 | tests/skill/frontmatter.test.mjs YAML 1.1 types + mapped fields + probe skill-frontmatter-date | your finding R5 no longer reproduces + no new defect in the fix's own lines | finding | R5.1 — equivalent YAML date with two separator spaces passes gate 2/2, but PyYAML reads a date. |
| R6 | kernel.md D-json structural vs token wording + Json.lean value comment | your finding R6 no longer reproduces + no new defect in the fix's own lines | pass (MAIN ruling; reviewer-1 left the row open) | `lake env lean` driver at 11e6076's parser: "truX" → 0 invalid literal, "tru" → 0, "\"abc" → 0 unterminated string, 23 digits → 0 integer longer than 20 digits (each the token's first byte, as the new sentence says), a control char → its own byte 3; Tests/Json pins \x → 1 invalid escape; the value comment now states fuel = parse's minus the calls above it |
| R9 | TrustMain.lean coreCtorIdxImpl discriminant/arity/builtin + probe trust-ctoridx-case | your finding R9 no longer reproduces + no new defect in the fix's own lines | pass | Original R9Ctor.lean now exits 0; indexed/parameterized genuine control accepted; one-ctor, Nat and Int have no implementation swap. |
| R12 | offload d7b809c .agent/tool loop + TestAgentToolRetriesFailedDownload | your finding R12 no longer reproduces + no new defect in the fix's own lines | pass | Original retry witness: three GETs, bounded sleeps; bad digest fails once. Go tests 3/3, recovery case 3.10 s. |

## Details

### R1 and R12 — original retry witness

`CURL_HOME=/home/developer/Projects/fvtrace/.scratch/sweep8/r2-tmp python3 -I /home/developer/Projects/fvtrace/.scratch/sweep8/r1-tmp/RetryWitness.py /home/developer/Projects/fvtrace/.scratch/sweep8/r2-fvtrace /home/developer/Projects/fvtrace/.scratch/sweep8/r2-offload /home/developer/Projects/fvtrace/.scratch/sweep8/r2-tmp` (rc 0): `fetch-tools.sh bad rc=1 GETs=1`; `tool bad rc=2 GETs=1`; both `delay rc=1 GETs=3`, and traces only show 1 s and 2 s sleeps. `bash tools/gate-probe.sh fetch_retry lean_version skill_frontmatter`: 9/9, fetch with the 618 → 503 + Retry-After: 6000 → success sequence. In the offload scratch checkout `GOPROXY=off go test ./tools -run "^TestAgentTool" -count=1 -v` rc 0, all 3 pass; extended recovery test 3.10 s.

### R2 — pin guards and ordering

In the fixed checkout `source tools/gate.sh; PATH=/home/developer/Projects/fvtrace/.scratch/sweep8/r2-tmp/leanpath/wrong:$PATH c_analyze` prints `is Lean 9.9.9, lean-toolchain pins 4.36.0`, rc 1; fixture clang was not called. `PATH=/home/developer/Projects/fvtrace/.scratch/sweep8/r2-tmp/leanpath/wrong:$PATH bash tools/fuzz.sh build` same diagnostic, rc 1. Original reorder witness with wrong lean first and two local elan occurrences later: source fixed hook twice → one local elan first, same PATH on second source, `lean_pinned` rc 0.

### R5.1 — major: optional separator space still bypasses YAML type guard

`tests/skill/frontmatter.test.mjs:55` — `if (nonString.some((r) => r.test(v)))`; the plain value still contains extra YAML separation whitespace by the time it reaches these anchored resolvers. At 11e6076, `FVTRACE_SKILL_MD=/home/developer/Projects/fvtrace/.scratch/sweep8/r1-tmp/dated-skill.md node --test tests/skill/` rejects the original one-space date (rc 1, pass 1 fail 1). `FVTRACE_SKILL_MD=/home/developer/Projects/fvtrace/.scratch/sweep8/r2-tmp/date-extra-space.md node --test tests/skill/` accepts `description:  2001-12-15` (rc 0, pass 2 fail 0). PyYAML 6.0.3 `safe_load(frontmatter)["description"]` returns `date: datetime.date(2001, 12, 15)` for both spellings. Oracle: every accepted skill description must be a YAML string; YAML treats these two spellings identically. Recommend refuse leading spaces in the strict subset or account for YAML separator normalization before classification.

### R9 — original replay

From the fixed checkout with tools/lean-env.sh sourced, compile fixed `TrustMain.lean` via `LEAN_PATH=/home/developer/Projects/fvtrace/.scratch/sweep8/r1-fvtrace/.lake/build/lib/lean lean -o /home/developer/Projects/fvtrace/.scratch/sweep8/r2-tmp/mods/TrustMain.olean TrustMain.lean`; then `LEAN_PATH=/home/developer/Projects/fvtrace/.scratch/sweep8/r2-tmp/mods:/home/developer/Projects/fvtrace/.scratch/sweep8/r1-fvtrace/.lake/build/lib/lean lean /home/developer/Projects/fvtrace/.scratch/sweep8/r1-tmp/R9Ctor.lean` → prints `1`, exits 0: the compiled witness still differs from kernel as intended, but audit rejects the hand-written pair. `lean /home/developer/Projects/fvtrace/.scratch/sweep8/r1-tmp/R9Positive.lean` with same path → rc 0; indexed control accepted, single/Nat/Int no swap. Imports reused from the first review: no proof/source changes relevant to these controls.

### R5.1 (re-review) — MAIN

Confirmed: the strict subset kept YAML's extra separator spaces in the value (`description:  2001-12-15` → js-test pass 2/2). Fixed: the key/value regexes take every separator space (`: +`), a new example asserts the refusal; the planted copy now fails with `SKILL.md:3: description: a plain value YAML reads as a non-string; quote it`.
