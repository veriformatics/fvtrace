# MAINTAIN — dependency + toolchain upgrade, third sweep (closed)

> Upgrade every dependency + toolchain pin to its latest release: list current vs latest per entry yourself; each major bump → its changelog's breaking changes against our call sites; adapt code, refresh lockfiles, rerun the full gate with scanners + drive each runnable `Artifacts` entry by its run command; a dependency held back earns a `.agent/deferred.md` row naming the blocker.
> Met when: every dependency is at its latest release or holds a `.agent/deferred.md` row, and the full gate command passes on a clean working tree.

Inventory, 2026-12-23 (latest = newest stable release; floor = `deps.md` 7-day release age; held entries' dates = their `deferred.md` rows):

| entry | pinned → latest | outcome |
|---|---|---|
| Lean (`lean-toolchain`) + `lean-runtime` | 4.37.0 → 4.37.1 | held: release age (12-24; row from sweep 9) |
| libuv headers (`tools/wasm.lock`) | 1.53.0 = the tag Lean 4.37 names | kept |
| Emscripten (`tools/wasm.lock`) | 6.0.13 → 7.0.5 | bumped (major; unit C) |
| Node (`.node-version`) | 26.13.1 → 26.15.1 | bumped to 26.15.0 (17 CVEs fixed since the pin); 26.15.1 held (12-24, no security note) |
| pnpm (`packageManager`) | 12.21.0 → 12.30.1 | bumped to 12.29.0 (RUSTSEC-2026-0650); 12.30.1 held (12-24): 12.30.0's Security notes = PowerShell shims + the Python interpreter lookup, neither run here |
| Python (CI `python-version`) | 3.15.2 → 3.15.3 | bumped |
| HACL* (`tools/vendor-hacl.sh`) | f557259 = `main` HEAD (no releases upstream) | kept |
| betterleaks (`tools/tools.lock`) | 1.9.0 → 2.0.3 | bumped to 2.0.2 (major; unit B); 2.0.3 held (12-23 18:34 UTC) |
| zizmor, elan-init | 1.31.1 → 1.33.1, 4.2.4 → 4.5.0 | bumped |
| actionlint, shellcheck | 1.7.12, 0.12.0 = latest | kept |
| stylelint, stylelint-config-standard | 17.16.0 → 18.2.0, 40.0.0 → 41.1.0 | bumped (majors; unit A) |
| @axe-core/playwright, @types/node, prettier | 4.14.0 → 4.14.1, 26.6.6 → 26.6.12, 3.9.10 → 3.10.3 | bumped |
| @playwright/test | 1.64.1 → 1.66.1 | bumped to 1.66.0; 1.66.1 held (12-24) |
| html-validate | 11.21.1 → 11.30.0 | bumped to 11.29.0; 11.30.0 held (12-27) |
| oxlint | 1.94.0 → 1.99.0 | bumped to 1.98.0; 1.99.0 held (12-28) |
| oxlint-tsgolint + typescript | 7.0.2007 → 7.1.2000, 7.0.2 → 7.1.2 | tsgolint bumped to 7.0.2009; the TypeScript 7.1 pair held (12-24) |
| ajv, culori, @types/culori | 8.20.0, 4.0.2, 4.0.1 = latest | kept |
| `pnpm-lock.yaml` transitives | floored refresh, 198 → 119 packages (stylelint 18 drops its globbing tree); argparse 3.0.5 + js-yaml 5.6.1 | refreshed; the two held (12-25, 12-26) |
| pnpm/action-setup, setup-node, codeql-action | v6.1.0 → v6.1.1, v7.1.0 → v7.2.0, v4.39.1 → v4.39.7 (GHSA-r4rr-x8p7-qv2x) | bumped |
| checkout, setup-python, cache, upload-artifact, download-artifact, attest-build-provenance | v7.0.1, v7.1.0, v6.1.0, v7.0.2, v8.0.2, v4.2.2 = latest; every pinned SHA = its tag's commit | kept |
| runners `ubuntu-26.04`(`-arm`), `macos-26`, `windows-2025` | = latest GA | kept; `macos-15` in `release.yml` = the floor (user ruling) |

Breaking-change review (majors, vs our call sites; detail in each unit's commit body):

- stylelint 18 + config 41: none reaches `stylelint 'web/**/*.css'` + `stylelint.config.mjs`; its new tree drops braces → the `audit` exemption for GHSA-vfj7-8cjw-p6xm retired (unit B), any advisory now fails.
- betterleaks 2: `dir` → `fs`; live validation + analysis reachable through its environment variables → `--validate=false --analyze=false`; merge commits' own changes unread by default (v1 too) → `--include=merges`.
- Emscripten 7: libc++ from LLVM 23 (fewer transitive includes: the runtime builds unchanged), `libclang_rt` split + `libemcc` (reaches `-nostdlib` links alone), mimalloc 3.7.1, Python floor 3.10 as before, default browser targets up to Chrome 93 | Firefox 92 | Safari 15.4 → the page's floor unmoved: old + new `engine.wasm` validate under the same features (legacy exception handling, bulk memory, sign extension, saturating conversion; no `exnref`); `-sWASM=2`, SCons, emrun, embind: unused. 7.0.0–7.0.4 skipped on upstream's advice (Binaryen warning, wrong `version.h`).

- [x] A (b07a9b2): npm toolchain, Node, pnpm, Actions, CI Python
- [x] B (2877bbf): scanners + elan-init, braces exemption out
- [x] C (bcd93fc): Emscripten 7.0.5
- [x] D (7cbae32), found on the way: GitHub had no macOS arm64 runner for this sweep's CI gates (17 such reds in the ledger since 11-04, each rerun by hand) → `tools/ci-gate.sh` classifies + asks again by itself
- [x] close: deferred rows (Node toolchain, betterleaks 2.0.3), this file
