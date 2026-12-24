---
paths:
  - "package.json"
  - "pnpm-lock.yaml"
  - ".node-version"
  - "lean-toolchain"
  - "tools/tools.lock"
  - "tools/wasm.lock"
  - "tools/vendor-hacl.sh"
  - "tools/vendor-fvdep.sh"
  - "vendor/**"
  - "renovate.json"
  - "tools/refresh-lock.sh"
  - "tools/fetch-tools.sh"
  - "tools/pin-tool.sh"
  - ".github/workflows/**"
---

# Dependency + toolchain pins

- Release age (user ruling): a release enters at least 7 days after its publication — Renovate's `minimumReleaseAge` (Node's = 8 days: its release index gives a day without a time, which the bot reads as midnight) + every manual bump alike (supply-chain quarantine: a hijacked publish is typically caught + pulled within days); a security release (its notes say so, or it fixes an advisory against the pinned version) enters at once. An age-held bump = a `.agent/deferred.md` row with its eligibility date; so is a release held by a blocker (row names it).
- Lockfile refresh under the same floor = `bash tools/refresh-lock.sh [PKG@VERSION...]` (removes `node_modules` + the lockfile, then resolves anew; its log shows `Progress: resolved N`). An adopted pin still inside the window fails it ("published at …, within the minimumReleaseAge cutoff", one line per package) → name each such package as an argument (a `packageManager` bump: pnpm + its `@pnpm/exe.<platform>` packages). `pnpm audit` (gate `audit`) decides whether a held transitive release fixes an advisory that reaches us.
- Bump recipes: scanners + elan `bash tools/pin-tool.sh <name> <version>` (every platform that the lock pins for it, one asset each; probe `pin_tool`); Emscripten + Lean runtime `bash tools/pin-wasm.sh emsdk|lean <version>` (law: `wasm.md`); an Action = the tag's commit SHA (annotated tag → `gh api repos/<repo>/git/tags/<sha>` → `.object.sha`) + `# vX.Y.Z`; HACL* = `rev` in `tools/vendor-hacl.sh`, then `--check` (byte-equal to the pinned digests) before `--verify`.
- fvdep (spec Decisions, Stack) = a library of Lean specifications (+ profiles that state how a real package deviates from one), no replacement packages. A specification is a total Lean function, so an operation that fvTrace's own Lean code needs + fvdep lists (`operations` in its `lifecycle-v1.json`) → its specification run as it is where that is fast enough: file + sha256 + id in `tools/vendor-fvdep.sh`, `bash tools/vendor-fvdep.sh`, `import Fvdep.…`. Too slow → an implementation of fvTrace's own, proved equal to the vendored specification in `Fvtrace/Proofs/`. Either way this toolchain compiles what ships; the gate's independent kernels replay fvTrace's own proofs alone, so they reach the second form's equality, and nothing about the specification itself (fvdep's theorems on it stay in fvdep). fvdep's own checker (`fvdep check`) stays outside the gate: another Lean release, 3 GB, + a tool build of about 7 min per fresh host, for the same equation. A retraction or removal of a version in use fails gate `audit` (probes `audit-fvdep-*`); an edited or extra file fails `vendor` (probes `vendor-fvdep-*`); a published version never changes, so nothing else moves the pin. Lock-file coverage = `fvdep scan .` (a network clone of fvdep, its `tool/` built): of the lock's 103 npm packages `semver@7.8.6` alone, through `html-validate`, which calls only `satisfies`: outside the profile (`parse`, `valid`, `compare`).
- Lock consistency: every line of one name in `tools/tools.lock` + `tools/wasm.lock` names one version (`tools/tools.lock` release tags name it too, each line well-formed, one per platform), checked by `tools/fetch-tools.sh` + `fvtrace-wasm` → a Renovate PR on either lock (one line's version token alone) fails CI until its recipe runs on the PR's branch; probe `locks`.
- A GitHub-hosted runner label newer than actionlint's table → `.github/actionlint.yaml` `self-hosted-runner.labels`, dropped once an actionlint release knows it.
