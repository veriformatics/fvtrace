# MAINTAIN — deferred rows, eighth sweep

> "Clear the rest of the deferred work to the extent possible now" (user request after the sweep-7 close; scope stated in the first message: every fvTrace `.agent/deferred.md` row + offload's two sweep-7 rows (stale loader, fetch retry); offload's older rows stay with its own sessions; the Lean 4.36.0 upgrade taken last, as the sweep-7 close listed it among the open items)

| row | commit | CI | outcome |
|---|---|---|---|
| fetch retry | f41a3a7 · 11e6076 (review R1) | 46582726065 · review-fixes run | closed: 3 bounded attempts, no Retry-After wait; probe `fetch_retry` (618, then 503 + Retry-After: 6000, then the asset) |
| lean-bin (pinned Lean) | 322b944 · 11e6076 (R2) | 46589728037 | closed: Lean stages + c-analyze + trust.sh + fuzz build refuse lean ≠ lean-toolchain; bootstrap → project-local elan (`.tools/elan`), first on PATH; probe `lean_version` |
| scale GUI rows on receipts | fbc0c78 | 46595102215 | closed: what-if rows demanded where the shape offers a what-if; scale-gui fails a disagreeing page |
| faithfulness sentence | 553c081 | 46595758427 | closed |
| skill frontmatter YAML | eb91bd8 · 11e6076 (R5) | 46596435964 | closed: strict YAML subset (YAML 1.2 core + PyYAML 1.1 implicit types) + Agent Skills fields; probe `skill_frontmatter` |
| `Json.parse` diagnostics | 700fb04 · 11e6076 (R6) | 46597161998 | closed: fuel `input.size + maxDepth`; D-json: structural causes at the first offending byte, token errors at the token's first byte; reference scanner + seeded property; fuel-line mutants 3/3 killed |
| `Tests/Scale` reuse-order error paths | a7f75cd | 46597906674 | closed: reversed + one-cycle at 16,000 within 20 s; red on a planted per-fact walk |
| meta-lint index in a linked worktree | 1428196 | 46598567993 | closed |
| offload `.agent/tool` stale loader | offload ea62084 | nixbox full gate 14/14; GitHub Gate 46590584810 | closed: a cached build whose ELF loader is gone → rebuilt; go installs static |
| offload `.agent/tool` fetch retry | offload e1621c4 · d7b809c (R12) | nixbox 14/14 ×2; GitHub 46590960709 | closed: 3 bounded attempts, no Retry-After wait |
| trust: Lean's ctorIdx (a find of the upgrade) | 4a2a157 · 11e6076 (R9) | 46599881216 | closed, a relaxation of the audit: Lean core's `T.ctorIdx` → `T.ctorIdx._impl` pair alone, both sides read (casesOn on the bound value, literal k; getObjTagNat of it; no runtime builtin) |
| Lean 4.36.0 (Renovate PR #6) | 6099db8 | 46600630050 (first 4.36 run: all four platforms) | done: lean-toolchain + lean-runtime pin, String order lemmas → Std, runtime patch without the String.toList hunk, self-trace re-pinned (12 replays + receipts), all six kernels accept |
| libuv headers | — | — | waits: Lean v4.36.0 names v1.48.0 (v4.37.0-rc1: v1.53.0) |
| fvapi client | — | — | waits: fvapi in IMPLEMENT |
| nixbox clamp | — | — | waits: the guard's first logged clamp; owed to the user: charger, cable + socket check, a Japanese mains cord in place of the travel adapter |
| close | this commit | its ci-gate | reviewer-1 (`maintain-deferred-8/reviewer-1.md`): 12 rows — R4 R8 R10 pass, R3 R7 R11 notes, R1 R2 R5 R6 R9 R12 findings, each confirmed by MAIN's own run, fixed in 11e6076 + offload d7b809c; re-review (`reviewer-1-rereview.md`): R1 R2 R9 R12 pass, R6 pass (MAIN ruling: the reviewer left it open), R5.1 (extra separator spaces kept a date past the subset) → fixed here (`: +`, red: `description:  2001-12-15` passed 2/2) |

After the close (its last check, a fuzz campaign on 4.36): `tools/fuzz.sh build` failed to link (Lean 4.36's libleanrt carries CaDiCaL) → `-lcadical`, as leanc links; json + page campaigns rc 0; the commit after the close, its CI branch `ci/fuzz-link` running fuzz.yml too.
Finds → `.agent/deferred.md`: `tools/scale-gui.mjs` on `questions` (select fails) + `invalid` (no board): GUI rows fail before + after the scale fix.
Host + gate repairs on the way: nixbox's rustup `stable` + its cached Go/Rust gate tools linked a GC'd glibc (reinstalled; rustfmt + clippy restored; offload README); main run 46556966669 (GitHub's HTTP 618) + offload Gate 46567503334 classed `flake`; offload nixbox `TestReviewA3SignalCancelsProjectLookup` = the PID-file race row (`flake`).
Rules upkeep: ops.md (Env: pinned Lean; tools: retry loop; js-test: skill frontmatter), lean.md (escape-hatch exception + probes; 4.36 String API), fast.md (GUI what-if rows), wasm.md (no String.toList hunk) current; ci.md, deps.md, examples.md, testing.md re-read, current.
