# reviewer-1 — M1 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-1-F1, reviewer-1-F2, reviewer-1-F3, reviewer-1-F5, reviewer-1-F7 | Read `Fvtrace/{Json,Decode,Encode,Digest}.lean`, `Fvtrace/Proofs/Json.lean`, `c/fvtrace_digest.c`, `c/hacl/Hacl_Hash_SHA2.h`, `schema/trace.schema.json`, `FvtraceFuzz.lean`, `FuzzMain.lean`, `tools/fuzz.sh`, `tools/fuzz/driver.c`, seams (`web/envelope.js`, `Fvtrace/{Model,Evaluate,Request,Snapshot,Session,Receipt,Store,Cli,Render}.lean`, `skill/fvtrace/references/trace-format.md`); ran native (285/285) + pure (265/265) M1 suites, `node --test tests/schema/` (67/67), `fvtrace-fuzz replay` (21/21), `vendor-hacl.sh --verify`, `clang --analyze`, `Json.c` tail-call + escape-scaling checks, `Digest.c` ABI compile check, TSan race check. |
| K | reviewer-1-F8 | Audited every M1 file for dead definitions, duplicated helpers, hot-path allocations, and parallelism (`rg` usage sweep across all project trees); zero dead lemmas in `Fvtrace/Proofs/Json.lean`; measured 15 MiB `Decode.valid*` RSS/time (`validSha` 72 MiB / 0.84 s vs `validText`/`validId`/`validDate` 416–439 MiB / 2.22–2.55 s). |
| S | reviewer-1-F3, reviewer-1-F4, reviewer-1-F7 | Checked every comment, docstring, diagnostic message, and contract sentence covering M1 (`kernel.md`, `units.md`, `trace-format.md`, `Fvtrace/{Json,Decode,Encode,Digest}.lean`, `Fvtrace/Proofs/Json.lean`, `c/fvtrace_digest.c`, `FvtraceFuzz.lean`, `FuzzMain.lean`, `tools/fuzz.sh`, `tools/fuzz/driver.c`); ran `lake exe fvtrace-trust` (`Spec.SortMembersAgree` proved, 27 claims, 0 findings). |
| V | reviewer-1-F4, reviewer-1-F5 | Read `Tests/{Json,Decode,Fields,Schema,Digest,Gen,Assets}.lean`, `Tests.lean`, `TestMain.lean`, `TestPure.lean`, `tests/schema/schema.test.mjs`, all 67 corpus cases, `FvtraceFuzz.lean`, `FuzzMain.lean`, `tools/gate-probe.sh` (`probe_c_headers`, `probe_fuzz`), `units.md` § Property-test audit + § Mutation credit; verified every test wired into `Tests.pure`/`Tests.native`/`js-test`/`fuzz`, independent oracles (`Tests/Digest` Python `hashlib` verified), and ran planted-defect checks on `FvtraceFuzz.decode` and `FvtraceFuzz.page`. |
| L-lean9 | pass | Read `lakefile.lean:108-120` (`inputDir (pkg.dir / "c") true (·.extension == some "h")` zipped into both `haclO` and `shimO`) and `tools/gate-probe.sh:977-993`; ran `bash tools/gate-probe.sh c_headers` on vflab (6/6 passed, planted `#error` in `c/hacl/Hacl_Hash_SHA2.h` fired rc=1). |
| L-testing1 | pass | Read `.claude/rules/testing.md:21`, `.agent/contracts/units.md` § Property-test audit, `Tests/{Json,Decode,Differential,Gen,Digest}.lean`; every M1 tested `kernel.md` predicate holds a seeded property with fixed seed printed on failure (`Tests/Json` `0x4A534F4E`..`+3`, `Tests/Decode` `0x44454344`..`+5`, `Tests/Differential.codecTests` `0x46565452414345`, `FvtraceFuzz.digest`); ran pure (265/265) + native (285/285) M1 suites. |
| L-testing2 | reviewer-1-F6 | Read `.claude/rules/testing.md:22`, `FvtraceFuzz.lean`, `FuzzMain.lean`, `tools/fuzz.sh`, `tools/fuzz/driver.c`, `.github/workflows/fuzz.yml`, `tools/lean-style.sh`, `TrustMain.lean`, `tools/gate.sh`; ran `bash tools/gate-probe.sh fuzz` (6/6 passed) and planted bad inputs (`import FvtraceFuzz` in `Main.lean`; dropping `digest` from `fuzz.yml` + `tools/fuzz.sh`). |
| F: Trace format | pass | Read `.agent/spec.md` `Decisions` (`Trace format`), `schema/trace.schema.json`, `Fvtrace/{Assets,Decode,Encode,Cli}.lean`, `Tests/Assets.lean`; ran built `.lake/build/bin/fvtrace schema` (rc=0, `cmp` byte-equal to `schema/trace.schema.json`, 11,103 bytes) and confirmed JSON-only `"fvtrace": 1` with zero external packages. |
| F: Trace model | pass | Read `.agent/spec.md` `Decisions` (`Trace model`) + `Intent`, `Fvtrace/{Model,Decode,Encode}.lean`, `schema/trace.schema.json`, `Tests/{Decode,Fields,Schema}.lean`; field-by-field seam check across schema, `Decode`, `Encode`, `Model`, `Evaluate`, and `web/envelope.js`; ran built `.lake/build/bin/fvtrace check` on `examples/fvtrace/trace.json` (rc=0), `tests/schema/cases/valid-restating-claim.json` (rc=0), and `tests/schema/cases/valid-every-field.json` (decoded all fields, WF checks ran). |

## Findings

### reviewer-1-F1 — minor · `c/fvtrace_digest.c:27,37,57` · FFI parameter-count mismatch with Lean 4.37 erased `IO.RealWorld` (C undefined behavior)

- **Contract**: `.agent/review.md` Lens C ("each function read with its callers + callees ... the language's classic pitfalls ruled out"); ISO C11/C17/C23 §6.5.2.2p9 (calling a function through a declaration whose parameter count disagrees with its definition is undefined behavior).
- **Why it is wrong**: Lean 4.37 erases `IO.RealWorld` from `@[extern]` `IO` calls, so `.lake/build/ir/Fvtrace/Digest.c:31,33,35` declares and calls `fvtrace_sha256_new()` (0 args), `fvtrace_sha256_update(lean_object*, lean_object*)` (2 args), and `fvtrace_sha256_finish(lean_object*)` (1 arg) — matching `tools/fuzz/driver.c:27,70` and `c/page_engine.c:10-12`. `c/fvtrace_digest.c:27,37,57` still defines all three with an extra `lean_obj_arg world` parameter (1, 3, and 2 args). It happens not to crash on non-LTO x86_64/ARM64 only because `(void)world;` discards the unread register, but breaks under LTO, CFI, strict C23, or calling conventions that enforce argument count.
- **Proof**:
  - Anchors (`rg -Fn` on `3a01d43`):
    - `c/fvtrace_digest.c:27`: `LEAN_EXPORT lean_obj_res fvtrace_sha256_new(lean_obj_arg world)`
    - `c/fvtrace_digest.c:37`: `LEAN_EXPORT lean_obj_res fvtrace_sha256_update(b_lean_obj_arg st, b_lean_obj_arg bytes,`
    - `c/fvtrace_digest.c:57`: `LEAN_EXPORT lean_obj_res fvtrace_sha256_finish(b_lean_obj_arg st, lean_obj_arg world)`
  - Red test (checking the compiler-generated caller declarations in `.lake/build/ir/Fvtrace/Digest.c` against `c/fvtrace_digest.c` in one translation unit; expected: rc 0, compatible prototypes):
    ```bash
    tmp="$(mktemp /tmp/abi-XXXXXX.c)"
    printf '#include "%s/.lake/build/ir/Fvtrace/Digest.c"\n#include "%s/c/fvtrace_digest.c"\n' "$(pwd)" "$(pwd)" >"$tmp"
    cc -fsyntax-only -I"$(lean --print-prefix)/include" -Ic/hacl -Ic/hacl/include -DKRML_VERIFIED_UINT128 "$tmp"
    rc=$?; rm -f "$tmp"; echo "rc=$rc"
    ```
  - Failing output on `3a01d43` (`rc=1`):
    ```text
    c/fvtrace_digest.c:27:26: error: conflicting types for ‘fvtrace_sha256_new’; have ‘lean_object *(lean_object *)’
    .lake/build/ir/Fvtrace/Digest.c:31:14: note: previous declaration of ‘fvtrace_sha256_new’ with type ‘lean_object *(void)’
    c/fvtrace_digest.c:37:26: error: conflicting types for ‘fvtrace_sha256_update’; have ‘lean_object *(lean_object *, lean_object *, lean_object *)’
    .lake/build/ir/Fvtrace/Digest.c:33:14: note: previous declaration of ‘fvtrace_sha256_update’ with type ‘lean_object *(lean_object *, lean_object *)’
    c/fvtrace_digest.c:57:26: error: conflicting types for ‘fvtrace_sha256_finish’; have ‘lean_object *(lean_object *, lean_object *)’
    .lake/build/ir/Fvtrace/Digest.c:35:14: note: previous declaration of ‘fvtrace_sha256_finish’ with type ‘lean_object *(lean_object *)’
    ```
- **Fix direction**: Remove `lean_obj_arg world` and `(void)world;` from all three definitions (`fvtrace_sha256_new(void)`, `fvtrace_sha256_update(b_lean_obj_arg st, b_lean_obj_arg bytes)`, `fvtrace_sha256_finish(b_lean_obj_arg st)`).

### reviewer-1-F2 — minor · `c/fvtrace_digest.c:8,20-21` · Non-atomic lazy initialization of `sha256_class` (C11 data race)

- **Contract**: `.agent/review.md` Lens C ("the language's classic pitfalls ruled out"); ISO C11 §5.1.2.4 (unsynchronized concurrent read and write of `static lean_external_class *sha256_class` is a data race / undefined behavior).
- **Why it is wrong**: `sha256_get_class` (`c/fvtrace_digest.c:19-24`) reads and assigns `static lean_external_class *sha256_class` without synchronization. `Fvtrace.Digest` exposes `Sha256.new` with no single-thread precondition, and the binary runs a multi-threaded `Std.Http` server (`Std.Async` worker pool). Two threads calling `fvtrace_sha256_new` concurrently on first use race on `sha256_class` (C11 UB and duplicate class registration).
- **Proof**:
  - Anchor (`rg -Fn` on `3a01d43`): `c/fvtrace_digest.c:20`: `if (sha256_class == NULL) {`
  - Red test (two POSIX threads calling `fvtrace_sha256_new` under ThreadSanitizer; expected: rc 0, zero data races in `c/fvtrace_digest.c`):
    ```bash
    tmp="$(mktemp -d)"
    cat >"$tmp/race.c" <<'C'
    #include <pthread.h>
    #include <lean/lean.h>
    void lean_initialize_runtime_module(void);
    extern lean_obj_res fvtrace_sha256_new(lean_obj_arg world);
    static void *worker(void *arg) { (void)arg; lean_dec_ref(fvtrace_sha256_new(lean_box(0))); return NULL; }
    int main(void) {
      lean_initialize_runtime_module();
      pthread_t t1, t2;
      pthread_create(&t1, NULL, worker, NULL); pthread_create(&t2, NULL, worker, NULL);
      pthread_join(t1, NULL); pthread_join(t2, NULL);
      return 0;
    }
    C
    prefix="$(lean --print-prefix)"
    gcc -fsanitize=thread -g -O1 -I"$prefix/include" -Ic/hacl -Ic/hacl/include -DKRML_VERIFIED_UINT128 \
      "$tmp/race.c" c/fvtrace_digest.c c/hacl/Hacl_Hash_SHA2.c \
      -L"$prefix/lib" -L"$prefix/lib/lean" -Wl,--start-group -lInit -lleanrt -Wl,--end-group \
      -lcadical -Wl,-Bstatic -lc++ -lc++abi -Wl,-Bdynamic -lgmp -luv -pthread -ldl -lrt -lm -o "$tmp/race"
    "$tmp/race"; rc=$?; rm -rf "$tmp"; echo "rc=$rc"
    ```
  - Failing output on `3a01d43` (`rc=66`):
    ```text
    WARNING: ThreadSanitizer: data race (pid=180)
      Read of size 8 at 0x555555d3d448 by thread T3:
        #0 sha256_get_class c/fvtrace_digest.c:20
        #1 fvtrace_sha256_new c/fvtrace_digest.c:33
      Previous write of size 8 at 0x555555d3d448 by thread T2:
        #0 sha256_get_class c/fvtrace_digest.c:21
        #1 fvtrace_sha256_new c/fvtrace_digest.c:33
      Location is global 'sha256_class' of size 8
    SUMMARY: ThreadSanitizer: data race c/fvtrace_digest.c:20 in sha256_get_class
    ```
- **Fix direction**: Guard `sha256_class` initialization with C11 `<stdatomic.h>` (acquire load + CAS on `_Atomic(lean_external_class *)`, or `call_once` / `pthread_once` / `InitOnceExecuteOnce`), portable across Linux/macOS/MinGW gcc and clang.

### reviewer-1-F3 — minor · `.agent/contracts/kernel.md:7`, `Fvtrace/Json.lean:122,164` · Contract claims `"invalid UTF-8 in string"` names the token's first byte and is pinned in `Tests/Json`

- **Contract**: `.agent/review.md` Lens S ("every comment, docstring, message + contract sentence about the module says what its code, proofs + tests establish, no more") and `.agent/contracts/kernel.md:7` D-json.
- **Why it is wrong**: `.agent/contracts/kernel.md:7` (edited in sweep 8 `11e6076`, R6) claims `a token's own error names the token's first byte (..., invalid UTF-8 in string; pinned in Tests/Json tests)`. In reality, `Json.parse` (`Fvtrace/Json.lean:288`) runs `input.validateUTF8` before calling `Parse.value` and always returns `{ offset := 0, message := "input is not UTF-8" }`. On `  "\xff"`, the string token starts at offset 2, yet `Json.parse` reports offset 0 with `"input is not UTF-8"`. Both `"invalid UTF-8 in string"` branches (`Fvtrace/Json.lean:122,164`) are unreachable through `Json.parse` (plain runs split only on ASCII bytes `< 0x80` and `pushUtf8` emits valid UTF-8), and `Tests/Json.lean:86` pins `(0, "input is not UTF-8")`, never `"invalid UTF-8 in string"`.
- **Proof**:
  - Anchors (`rg -Fn` on `3a01d43`):
    - `.agent/contracts/kernel.md:7`: `` `unterminated string`, `invalid UTF-8 in string`; pinned in Tests/Json `tests` ``
    - `Fvtrace/Json.lean:288`: `if !input.validateUTF8 then .error { offset := 0, message := "input is not UTF-8" }`
    - `Fvtrace/Json.lean:122` (and `:164`): `| none => fail i "invalid UTF-8 in string"`
    - `Tests/Json.lean:86`: `checkEq "json: invalid UTF-8 rejected" (e.offset, e.message) (0, "input is not UTF-8")`
  - Negative + positive search control: `rg -Fn 'invalid UTF-8 in string' Tests/` returns rc=1 (0 matches); positive control `rg -Fn 'input is not UTF-8' Tests/` returns rc=0 (1 match, `Tests/Json.lean:86`).
  - Red test (contract expects offset 2 + `"invalid UTF-8 in string"` for `  "\xff"`):
    ```bash
    lake env lean --run /dev/stdin <<'LEAN'
    import Fvtrace.Json
    def main : IO Unit := IO.println (repr (Fvtrace.Json.parse (ByteArray.mk #[32, 32, 34, 0xff, 34])))
    LEAN
    ```
  - Output on `3a01d43`:
    ```text
    Except.error { offset := 0, message := "input is not UTF-8" }
    ```
- **Fix direction**: Update `.agent/contracts/kernel.md:7` D-json to state that invalid UTF-8 is rejected up front at offset 0 with `"input is not UTF-8"` (removing `"invalid UTF-8 in string"` from the token-error list) and note or remove the unreachable fallback at `Fvtrace/Json.lean:122,164`.

### reviewer-1-F4 — minor · `FvtraceFuzz.lean:89` · `decode` fuzz target checks re-encoded equality instead of G-codec `decode (encode t) = t`

- **Contract**: `.agent/contracts/kernel.md:11` (`G-codec: decode (encode t) = t for every decoded trace`), `.claude/rules/testing.md:22` (`decode (G-codec + WF check)`), `FvtraceFuzz.lean:78` (`G-codec: a decoded trace encodes to a document that decodes back to the same trace`), `.agent/review.md` Lens V ("each purpose-built check can fail + fires on its planted input") and Lens S.
- **Why it is wrong**: `FvtraceFuzz.lean:89` checks `if (Encode.trace u).canonical != text then 2`, which tests idempotence `encode (decode (encode t)) = encode t` rather than round-trip equality `u = t`. Whenever `Encode.trace` drops or alters a field that does not affect `(Check.violations _).length` (such as `fact.why`, `claim.headline`, `analysis.source`, `review.note`, `artifact.role`, or `claim.latent`), `decode (encode t) ≠ t` yet `(Encode.trace u).canonical == text` holds and `FvtraceFuzz.decode` silently returns `0`. `Trace` already derives `DecidableEq` (`Fvtrace/Model.lean:180`).
- **Proof**:
  - Anchors (`rg -Fn` on `3a01d43`):
    - `FvtraceFuzz.lean:78`: `G-codec: a decoded trace encodes to a document that decodes back to the same trace`
    - `FvtraceFuzz.lean:89`: `if (Encode.trace u).canonical != text then 2`
  - Red test (plant a G-codec bug dropping `fact.why` in `Fvtrace/Encode.lean:49`, rebuild `«fvtrace-fuzz»`, replay `tests/fuzz`, and check `decode (encode t) == t` on `tests/fuzz/decode/synthetic`; expected: `fuzz-replay decode` fails with property 2, rc 1):
    ```bash
    cp Fvtrace/Encode.lean /tmp/Encode.lean.bak
    sed -i 's/optField "why" str f\.why/[]/' Fvtrace/Encode.lean
    lake build «fvtrace-fuzz» >/dev/null
    LEAN_ABORT_ON_PANIC=1 .lake/build/bin/fvtrace-fuzz replay tests/fuzz; echo "replay_rc=$?"
    lake env lean --run /dev/stdin <<'LEAN'
    import Fvtrace.Decode
    import Fvtrace.Encode
    def main : IO Unit := do
      let .ok t := Fvtrace.decodeTrace (← IO.FS.readBinFile "tests/fuzz/decode/synthetic") | return
      let .ok u := Fvtrace.decodeTrace (Fvtrace.Encode.trace t).canonical.toUTF8 | return
      IO.println s!"decode(encode t) == t: {u == t}"
    LEAN
    mv /tmp/Encode.lean.bak Fvtrace/Encode.lean
    ```
  - Failing output on `3a01d43` (target passes silently despite broken G-codec):
    ```text
    fuzz-replay decode: 2 inputs, 0 failed
    replay_rc=0
    decode(encode t) == t: false
    ```
- **Fix direction**: Replace `if (Encode.trace u).canonical != text then 2` with `if u != t then 2` in `FvtraceFuzz.lean:89` (also avoids a redundant `Encode.trace` + `.canonical`).

### reviewer-1-F5 — minor · `FvtraceFuzz.lean:127-132` · `page` replay skips `Snapshot.Engine.load` whenever bytes after NUL are invalid UTF-8, diverging from `tools/fuzz/driver.c:55-65`

- **Contract**: `.claude/rules/testing.md:22` (`page (c/page_engine.c's load + answer; the replay calls the Lean entries it wraps)`, `Per commit = gate fuzz (fvtrace-fuzz replay tests/fuzz: every file under tests/fuzz/<target>/, unsanitized, same Lean code)`, `A crash found → fix its cause, then pin the input as tests/fuzz/<target>/<name>`), `.agent/review.md` Lens C & V.
- **Why it is wrong**: In `tools/fuzz/driver.c:55-65`, `fvtrace_load` runs on the bytes before the first NUL regardless of the bytes after it, and if `load` fails the trailing bytes are never read. In `FvtraceFuzz.lean:127-132`, `page` matches `String.fromUTF8? snapshot, String.fromUTF8? req` together before calling `Snapshot.Engine.load`. Any libFuzzer crash input that triggers a `Snapshot.Engine.load` defect while carrying a mutated non-UTF-8 byte after `\0` aborts `driver.c`, yet silently returns `0` when pinned and replayed by `fvtrace-fuzz replay`.
- **Proof**:
  - Anchors (`rg -Fn` on `3a01d43`):
    - `FvtraceFuzz.lean:127`: `match String.fromUTF8? snapshot, String.fromUTF8? req with`
    - `tools/fuzz/driver.c:55`: `char *problem = fvtrace_load((const char *)data, snapshot_len, &len);`
  - Red test (plant an empty error string in `Snapshot.Engine.load` so `page` must return property code `1`, then feed `"{}"` vs `"{}\0\xff"` — both have the identical snapshot `"{}"` before NUL, and `driver.c` never touches `\xff` because `load` fails; expected: both return `1`):
    ```bash
    cp Fvtrace/Snapshot.lean /tmp/Snapshot.lean.bak
    sed -i 's/| \.error m => \.error (problem "invalid" m)\.pretty/| .error _ => .error ""/' Fvtrace/Snapshot.lean
    lake build FvtraceFuzz >/dev/null
    lake env lean --run /dev/stdin <<'LEAN'
    import FvtraceFuzz
    def main : IO Unit := do
      let snap := "{}".toUTF8
      IO.println s!"page(snap only) = {← FvtraceFuzz.page snap}"
      IO.println s!"page(snap + NUL + 0xff) = {← FvtraceFuzz.page (snap ++ ByteArray.mk #[0, 0xff])}"
    LEAN
    mv /tmp/Snapshot.lean.bak Fvtrace/Snapshot.lean
    ```
  - Failing output on `3a01d43`:
    ```text
    page(snap only) = 1
    page(snap + NUL + 0xff) = 0
    ```
- **Fix direction**: Decode `snapshot` and call `Snapshot.Engine.load` before inspecting `req`, checking `String.fromUTF8? req` only inside the `.ok e` branch (or invoke `c/page_engine.c` via FFI in `fvtrace-fuzz` so replay exercises the raw-byte bridge directly).

### reviewer-1-F6 — minor · `.claude/rules/testing.md:22`, `tools/lean-style.sh:27-35`, `tools/gate.sh:349-410` · Tool-decidable fuzz-target rules lack gate checks (`L-testing2`)

- **Contract**: `.agent/review.md` Lens L ("a tool-decidable clause → its gate check named + run on a planted bad input (none or silent = finding, fixed by wiring the check)") and `.claude/rules/testing.md:22`:
  - `Fuzz targets = FvtraceFuzz.lean (dev-only lib; never in fvtrace)`
  - `Campaign = bash tools/fuzz.sh run TARGET SECONDS ... = CI fuzz.yml (daily, 600 s per target; crash input → job artifact)`
- **Why it is wrong**:
  1. Neither `tools/lean-style.sh` nor `TrustMain.lean` prevents shipped modules (`Main.lean`, `Fvtrace/**`) from importing `FvtraceFuzz`, even though Lake allows any target in the same package to import `FvtraceFuzz` and link it into `fvtrace`.
  2. Neither `tools/gate.sh` (`fanout`/`provision`) nor `fuzz` verifies that `tools/fuzz.sh`'s `targets` list (`tools/fuzz.sh:16`) and `.github/workflows/fuzz.yml`'s `matrix.target` (`fuzz.yml:27`) match `FvtraceFuzz.targets` / `tests/fuzz/`.
- **Proof**:
  - Anchor (`rg -Fn` on `3a01d43`): `.claude/rules/testing.md:22`: ``Fuzz targets = `FvtraceFuzz.lean` (dev-only lib; never in `fvtrace`)``
  - Red test 1 (plant `import FvtraceFuzz` in `Main.lean`; expected: `lean-style` or `fvtrace-trust` fails):
    ```bash
    cp Main.lean /tmp/Main.lean.bak
    sed -i '1i import FvtraceFuzz' Main.lean
    bash tools/lean-style.sh; r1=$?
    lake build fvtrace >/dev/null; r2=$?
    lake exe fvtrace-trust | tail -2; r3=${PIPESTATUS[0]}
    echo "rcs: lean-style=$r1 build_fvtrace=$r2 trust=$r3"
    mv /tmp/Main.lean.bak Main.lean
    ```
    Failing output on `3a01d43`: `trust: 27 claims, 0 findings` and `rcs: lean-style=0 build_fvtrace=0 trust=0` (completely silent; `FvtraceFuzz` linked into `fvtrace`).
  - Red test 2 (drop `digest` from `.github/workflows/fuzz.yml` and `tools/fuzz.sh`; expected: `fanout` fails):
    ```bash
    cp .github/workflows/fuzz.yml /tmp/fuzz.yml.bak; cp tools/fuzz.sh /tmp/fuzz.sh.bak
    sed -i 's/, digest//' .github/workflows/fuzz.yml; sed -i 's/ digest)/)/' tools/fuzz.sh
    bash -c 'source tools/gate.sh; fanout; r1=$?; workflows; r2=$?; shell; r3=$?; fuzz; r4=$?; echo "rcs: fanout=$r1 workflows=$r2 shell=$r3 fuzz=$r4"'
    mv /tmp/fuzz.yml.bak .github/workflows/fuzz.yml; mv /tmp/fuzz.sh.bak tools/fuzz.sh
    ```
    Failing output on `3a01d43`: `rcs: fanout=0 workflows=0 shell=0 fuzz=0` (completely silent).
- **Fix direction**: Extend `tools/lean-style.sh` (with a `probe_layout` plant) to reject `^import FvtraceFuzz` outside `FuzzMain.lean` / `Tests*`, and extend `tools/gate.sh` `provision` (with a `probe_provision` plant) to assert `tools/fuzz.sh targets` = `.github/workflows/fuzz.yml` `matrix.target` = target folders under `tests/fuzz/`.

### reviewer-1-F7 — minor · `skill/fvtrace/references/trace-format.md:3,25`, `Fvtrace/Decode.lean:83` · Seam mismatch on D-text ("non-empty" vs non-blank) and optional `artifacts`

- **Contract**: `.agent/contracts/kernel.md:9` (`D-text: text fields hold a character other than space + \n (non-blank) and no C0 control char except \n.`), `.agent/contracts/kernel.md:8` (`Defaults when absent: ... artifacts ... = []`), `.agent/review.md` Lens S and Seam (`schema ↔ Fvtrace/Decode.lean ↔ skill/fvtrace/references/trace-format.md`).
- **Why it is wrong**: Commit `72da483` corrected `kernel.md` D-text from "non-empty" to non-blank to match `schema/trace.schema.json:439` and `Decode.validText` (`Fvtrace/Decode.lean:45`), but left `trace-format.md:3` claiming `Texts are non-empty and contain no control characters except newlines.` (which admits `"   "` and `"\n"`, both rejected by schema and decoder) and `Fvtrace/Decode.lean:83` printing `"text must be non-empty and free of control characters"` (telling a user whose text is `"   "` that it must be non-empty, while also omitting that `\n` is allowed). Additionally, `trace-format.md:25` writes `"artifacts": [...]` without `?` (unlike every other optional key in that inline object), contradicting line 3 (`The arrays ... artifacts ... may be absent`) and `schema/trace.schema.json:161`.
- **Proof**:
  - Anchors (`rg -Fn` on `3a01d43`):
    - `skill/fvtrace/references/trace-format.md:3`: `Texts are non-empty and contain no control characters except newlines.`
    - `skill/fvtrace/references/trace-format.md:25`: `{"summary", "artifacts": [{"path", "sha256"?, "role"?}]`
    - `Fvtrace/Decode.lean:83`: `"text must be non-empty and free of control characters"`
  - Contradicting behavior on `3a01d43` (non-empty `"   "` rejected by both schema and decoder):
    ```bash
    tmp="$(mktemp -d)"
    FVTRACE_HOME="$tmp" .lake/build/bin/fvtrace check --json --trace tests/schema/cases/invalid-space-only-text.json
    rc=$?; rm -rf "$tmp"; echo "rc=$rc"
    ```
    Output (`rc=1`): `"code": "invalid-text", "path": "/facts/0/text", "message": "text must be non-empty and free of control characters"`.
- **Fix direction**: State the non-blank rule in `trace-format.md:3` (must contain a character other than space or newline), add `?` to `"artifacts"?` in `trace-format.md:25`, and reword `Fvtrace/Decode.lean:83` to `"text must contain a non-space, non-newline character and no control characters except newlines"`.

### reviewer-1-F8 — minor · `Fvtrace/Decode.lean:40-41,45,50-51` · Hot-path `s.toList` allocations in `validText`, `validId`, `validDate`

- **Contract**: `.agent/law/late.md` Review (`Cleanup`: `startup + hot paths lean`) and `.agent/review.md` Lens K (`startup + hot paths lean`).
- **Why it is wrong**: `Decode.validText` (`Fvtrace/Decode.lean:45`) calls `!s.toList.all Char.isWhitespace` right next to `s.all` on the same line, allocating a full `List Char` (~24 bytes per character) for every text field in every trace. Similarly, `Decode.validId` (`:40-41`) and `Decode.validDate` (`:50-51`) materialize `s.toList` before checking `s.length ≤ 64` or `s.length == 10`. By contrast, `Decode.validSha` (`:48`) checks `s.length == 64 && s.all ...` with zero list allocation. On a 15 MiB string inside the 16 MiB trace cap, those three validators allocate ~350 MiB of throwaway list nodes and run ~3× slower than `validSha`.
- **Proof**:
  - Anchors (`rg -Fn` on `3a01d43`):
    - `Fvtrace/Decode.lean:41`: `| c :: cs => isIdStart c && cs.all isIdChar && s.length ≤ 64`
    - `Fvtrace/Decode.lean:45`: `!s.toList.all Char.isWhitespace && s.all fun c => c == '\n' || c.toNat ≥ 32`
    - `Fvtrace/Decode.lean:50`: `def validDate (s : String) : Bool :=`
  - Measurement on `3a01d43` (same 15 MiB ASCII string in `review.digest`, `analysis.summary`, `analysis.id`, and `review.date`; expected: comparable to `validSha`'s O(1) extra memory):
    ```bash
    tmp="$(mktemp -d)"
    python3 - <<PY
    import subprocess, os
    big = "a" * (15 * 1024 * 1024)
    cases = {
      "15MiB_sha":  '{"fvtrace":1,"analysis":{"id":"A","title":"T","summary":"S"},"subjects":[{"id":"S","title":"S","kind":"existing"}],"questions":[],"facts":[],"claims":[],"review":{"reviewer":"R","date":"2026-10-19","digest":"'+big+'"}}',
      "15MiB_text": '{"fvtrace":1,"analysis":{"id":"A","title":"T","summary":"'+big+'"},"subjects":[{"id":"S","title":"S","kind":"existing"}],"questions":[],"facts":[],"claims":[]}',
      "15MiB_id":   '{"fvtrace":1,"analysis":{"id":"'+big+'","title":"T","summary":"S"},"subjects":[{"id":"S","title":"S","kind":"existing"}],"questions":[],"facts":[],"claims":[]}',
      "15MiB_date": '{"fvtrace":1,"analysis":{"id":"A","title":"T","summary":"S"},"subjects":[{"id":"S","title":"S","kind":"existing"}],"questions":[],"facts":[],"claims":[],"review":{"reviewer":"R","date":"'+big+'","digest":"'+"a"*64+'"}}',
    }
    for name, body in cases.items():
      p = f"$tmp/{name}.json"; open(p, "w").write(body)
      r = subprocess.run(["/usr/bin/time", "-f", "%es %M KiB", ".lake/build/bin/fvtrace", "check", "--trace", p], env={**os.environ, "FVTRACE_HOME": "$tmp/h"}, capture_output=True, text=True)
      print(name, r.returncode, r.stderr.strip().splitlines()[-1])
    PY
    rm -rf "$tmp"
    ```
  - Output on `3a01d43`:
    ```text
    15MiB_sha:  rc=1 0.84s  72368 KiB
    15MiB_text: rc=0 2.42s 416444 KiB
    15MiB_id:   rc=1 2.55s 438788 KiB
    15MiB_date: rc=1 2.22s 416436 KiB
    ```
- **Fix direction**: Use `!s.all Char.isWhitespace` in `validText`, and check `s.utf8ByteSize ≤ 64` (resp. `s.utf8ByteSize == 10`) before `s.toList` in `validId` and `validDate`.

## Register

- `Fvtrace/Encode.lean:8`: Module docstring states `Absent options + empty optional lists + latent = false are omitted`, omitting `restates = false` (`:55`) and empty `failure` (`:67`).
- `tools/fuzz.sh:56,66-70`: `compile` tracks `$src -nt $obj` alone without checking `c/hacl/*.h` timestamps (only benign header edits can stay stale because `lake build «fvtrace-fuzz»` runs `extern_lib fvtracec` first, and `c/hacl/` is vendored read-only), and compiles the 22 Lean C modules sequentially rather than in parallel (~5 min cold build on `vflab`).
- `tests/schema/schema.test.mjs:25`: `decoder-only-*` corpus files are skipped (`continue`) instead of asserting `validate(doc) === true` to confirm they remain genuinely schema-accepted.
- `Fvtrace/Digest.lean:25`: `Sha256.finish` documents "the state stays usable" (guaranteed by `c/hacl/Hacl_Hash_SHA2.h:76`), but no test in `Tests/Digest.lean` calls `update` + `finish` again after an initial `finish`.
- `tools/fuzz/driver.c:55`: Passes `(const char *)data` with `snapshot_len = 0` to `fvtrace_load` when `size == 0`, unlike line 69 which guards `if (size) memcpy(...)` for the other targets.

## Obstacles

- `tools/fuzz.sh build` / `run` (sanitized libFuzzer linking and live campaign execution) could not finish linking on `vflab`: `vflab` provides only `.tools/deb/usr/bin/clang` without `libclang_rt.fuzzer.a`, `libclang_rt.asan.a`, or `libstdc++` (link failed with `cannot find ... libclang_rt.fuzzer.a` / `-lstdc++`). All 22 Lean C modules, `c/hacl/Hacl_Hash_SHA2.c`, `c/fvtrace_digest.c`, `c/page_engine.c`, and `tools/fuzz/driver.c` compiled cleanly under `-fsanitize=address,undefined -fsanitize=fuzzer-no-link`, and `fvtrace-fuzz replay tests/fuzz` (21/21) plus `bash tools/gate-probe.sh fuzz` (6/6) ran natively on `vflab`.
- `Fvtrace/Digest.lean` mutation credit (`node tools/mutate.mjs Fvtrace/Digest.lean --list`: 2 sites, `:32 16 → 17` and `:46 1048576 → 1048577`) was inspected by `--list` rather than running a fresh mutation campaign; prior credit is recorded under U4 in `.agent/contracts/units.md`.

reviewer-1-DONE-1
