---
paths:
  - "examples/**"
  - "Fvtrace/Spec/**"
  - "Fvtrace/Proofs/**"
  - "Fvtrace/Receipt.lean"
  - "Fvtrace/Receipt/Basic.lean"
  - "Fvtrace/Server.lean"
  - "Tests/Receipt.lean"
  - "Tests/Server.lean"
  - "tools/vendor-hacl.sh"
  - "c/fvtrace_digest.c"
  - "README.md"
---

# Examples

- `examples/fvtrace/trace.json` = fvTrace's own claims, each fact pinned to the Spec + Proofs files (or code + tests) that back it; `examples/synthetic/` = the synthetic study with its tiny project folder. Gate stage `examples` runs `fvtrace check --strict` on both (valid, every warning waived, every receipt current) + compares each with a re-pinned copy: `check` reads no receipt of a tested fact (I2, T1, T2). `paths:` above cover every file that the self-trace pins (gate `spec`).
- Editing a file the self-trace names stales its receipt (the stage fails, by design: the trace claims what the current proofs say). After the gate's `trust` stage passes on the edit, re-pin: `.lake/build/bin/fvtrace pin --trace examples/fvtrace/trace.json --project .` and commit the trace with the edit. A new or renamed Spec claim the self-trace cites → update its fact + `statement`, then re-pin.
- The README's self-trace section states its verdicts; `Tests/Engine.lean` `acceptanceTests` pins them (C1, C3–C6, C8, C9 Fully supported; C2 + C7 Pending verification): a change to the self-trace that moves one updates both; gate `examples` holds the README's counts (number words) equal to the engine's + covering every claim (probe `examples`).
- Each proof fact (P*) replays its statement fingerprint (`bash tools/statement.sh <Spec claim>`); the `trust` stage refuses a proved statement without its replay + pinned output (probe `trust_replays`), since `verify --run` passes over a fact that names none. A change to a definition a statement reads (engine, model) changes it: the `trust` stage fails until the replay outputs are re-pinned with `.lake/build/bin/fvtrace pin --replay --trace examples/fvtrace/trace.json --project .` (about 1 min), committed with the edit once the change is intended.
- Probes `examples-stale-receipt` (a line planted in `Fvtrace/Proofs/Plan.lean`) + `examples-stale-tested` (in `Tests/Receipt.lean`) fire.
