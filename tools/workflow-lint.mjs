// Relations between the workflows, the scripts they run + the gate's shards that no workflow linter
// reads (ci.md, release.md, wasm.md CI cache; actionlint + zizmor hold each file's own shape),
// checked on the parsed YAML: a comment, a disabled step or text inside a block scalar counts as
// absent. rc 1 + one line per broken relation. Run by gate stage `fanout`:
// node tools/workflow-lint.mjs SHARD,... BUILDING_SHARD,... (tools/gate.sh STAGES).
import { existsSync, readFileSync } from "node:fs";
import { at, list, load, map, text } from "./yaml.mjs";

/** @typedef {import("./yaml.mjs").Map} Map */

/** @type {string[]} */
const problems = [];
const [shards = [], building = []] = process.argv.slice(2).map((a) => a.split(",").filter(Boolean));
if (!shards.length || !building.length) throw new Error("usage: workflow-lint.mjs SHARDS BUILDING");

const wf = (/** @type {string} */ name) => `.github/workflows/${name}.yml`;
const act = ".github/actions/page-engine/action.yml";
const gate = load(wf("gate"));
const build = load(wf("build"));
const release = load(wf("release"));
const fuzz = load(wf("fuzz"));
const codeql = load(wf("codeql"));
const engine = load(act);
/** One script's `name=value` | `name=(a b)` line. @param {string} file @param {string} name */
const scriptValue = (file, name) =>
  new RegExp(`^${name}=\\(?([^)\\n]*)\\)?$`, "m").exec(readFileSync(file, "utf8"))?.[1] ?? "";

/** @param {string} file @param {string} what @param {unknown} got @param {unknown} want */
const same = (file, what, got, want) => {
  if (JSON.stringify(got) !== JSON.stringify(want))
    problems.push(`${file}: ${what} is ${text(got)}, not ${text(want)}`);
};
/** @param {unknown[]} xs */
const sorted = (xs) => xs.map(text).toSorted();
/** @param {Map} job @returns {Map[]} */
const steps = (job) => list(job["steps"]).map(map);
/** The conditional steps whose condition `only` compared. @type {Set<Map>} */
const compared = new Set();
/** The one step that runs `run` | uses `uses`: always, its failure the job's failure.
 * @param {string} file @param {Map} job @param {string} run @param {unknown} [condition] */
const only = (file, job, run, condition) => {
  const found = steps(job).filter(
    (s) => s["run"] === run || text(s["uses"]).replace(/@[0-9a-f]{40}$/, "") === run,
  );
  const [step] = found;
  if (found.length !== 1 || !step)
    problems.push(`${file}: ${found.length} steps are \`${run}\`, not 1`);
  else {
    compared.add(step);
    if (step["if"] !== condition)
      problems.push(`${file}: step \`${run}\` runs if ${text(step["if"])}, not ${text(condition)}`);
  }
  return step ?? {};
};
/** @param {string} file @param {Map} job @param {Map} first @param {Map} then @param {string} what */
const before = (file, job, first, then, what) => {
  const all = steps(job);
  const [i, j] = [
    all.findIndex((s) => s["run"] === first["run"] && s["uses"] === first["uses"]),
    all.findIndex((s) => s["run"] === then["run"] && s["uses"] === then["uses"]),
  ];
  if (i < 0 || j < 0 || i > j) problems.push(`${file}: ${what}`);
};

/** Every job of every file. @type {[file: string, name: string, job: Map][]} */
const jobs = [
  [wf("gate"), gate],
  [wf("build"), build],
  [wf("release"), release],
  [wf("fuzz"), fuzz],
  [wf("codeql"), codeql],
  [act, { jobs: { composite: at(engine, "runs") } }],
].flatMap(([file, tree]) =>
  Object.entries(map(map(tree)["jobs"])).map(
    ([name, value]) => /** @type {[string, string, Map]} */ ([text(file), name, map(value)]),
  ),
);

/** @param {string} name @param {Map} job @param {Map} part the job or one of its steps */
const labelled = (name, job, part) =>
  part === job ? `job ${name}` : `job ${name}, step "${text(part["name"])}"`;

// The jobs, in every file: a repository path a step or a job names exists; no job or step lets a
// failure pass; no matrix leaves a listed job out; a Lean install ends within 10 minutes (each of
// its attempts is bounded: install-lean.sh).
for (const [file, name, job] of jobs) {
  for (const part of [job, ...steps(job)])
    if (part["continue-on-error"] !== undefined)
      problems.push(`${file}: ${labelled(name, job, part)} lets its failure pass`);
  if (at(job, "strategy", "matrix", "exclude") !== undefined)
    problems.push(`${file}: job ${name}'s matrix excludes a job that it lists`);
  for (const used of [job["uses"], ...steps(job).map((s) => s["uses"])]) {
    const path = /^\$\/(.*)$/.exec(text(used))?.[1];
    if (path && !existsSync(path) && !existsSync(`${path}/action.yml`))
      problems.push(`${text(file)}: ${text(used)} names no file`);
  }
  for (const s of steps(job))
    if (s["run"] === "bash tools/install-lean.sh" && Number(s["timeout-minutes"] ?? 999) > 10)
      problems.push(
        `${text(file)}: the Lean install is bounded at ${text(s["timeout-minutes"])} min, not 10`,
      );
}

// gate.yml: one job per shard of tools/gate.sh on every push to main + ci/**, pull request + week.
const job = map(at(gate, "jobs", "gate"));
const shardRun = 'bash tools/gate.sh --shard "$SHARD"';
same(wf("gate"), "on.push.branches", at(gate, "on", "push", "branches"), ["main", "ci/**"]);
for (const event of ["pull_request", "schedule"])
  if (!(event in map(gate["on"]))) problems.push(`${wf("gate")}: no ${event} run`);
same(
  wf("gate"),
  "the shard matrix",
  sorted(list(at(job, "strategy", "matrix", "shard"))),
  sorted(shards),
);
same(wf("gate"), "SHARD", at(job, "env", "SHARD"), "${{ matrix.shard }}");
same(wf("gate"), "job gate's condition", job["if"], undefined);
const shardStep = only(wf("gate"), job, shardRun);
if (steps(job).some((s) => "SHARD" in map(s["env"])))
  problems.push(`${wf("gate")}: a step sets SHARD itself`);
same(wf("gate"), "portability", at(gate, "jobs", "portability"), { uses: `$/${wf("build")}` });

// The page engine's prerequisites come before every Lean build, on each shard that builds.
const enginePath = "$/.github/actions/page-engine";
const idle = shards.filter((s) => !building.includes(s));
const builds = idle.length === 1 ? `matrix.shard != '${idle[0] ?? ""}'` : undefined;
const gatePrep = only(wf("gate"), job, enginePath, builds);
same(
  wf("gate"),
  "the engine cache switch",
  at(gatePrep, "with", "cache"),
  "${{ github.event_name != 'schedule' }}",
);
before(wf("gate"), job, gatePrep, shardStep, "builds without the page-engine step before it");

// The Lake build cache (gate.yml alone; a release builds from scratch): per shard + OS + arch +
// toolchain, the newest earlier commit's when this one has none, none on the weekly run.
const cacheUse = "actions/cache";
const lake = only(
  wf("gate"),
  job,
  cacheUse,
  `${builds ?? "true"} && github.event_name != 'schedule'`,
);
const lakeKey =
  "lake-${{ matrix.shard }}-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('lean-toolchain') }}-";
same(wf("gate"), "the Lake cache key", at(lake, "with", "key"), lakeKey + "${{ github.sha }}");
same(
  wf("gate"),
  "the Lake cache's restore-keys",
  text(at(lake, "with", "restore-keys")).trim(),
  lakeKey,
);
same(
  wf("gate"),
  "the Lake cache's paths",
  text(at(lake, "with", "path"))
    .trim()
    .split("\n"),
  [".lake/build/*", "!.lake/build/wasm", ".lake/trust"],
);
before(wf("gate"), job, lake, shardStep, "restores the Lake build after the gate step");
for (const [file, tree] of [
  [wf("build"), build],
  [wf("release"), release],
])
  for (const j of Object.values(map(map(tree)["jobs"])).map(map))
    for (const s of steps(j))
      if (
        text(s["uses"]).startsWith("actions/cache") ||
        text(at(s, "with", "path")).includes(".lake/")
      )
        problems.push(`${text(file)} caches the Lake build (a release builds from scratch)`);

// The composite action: Python for Emscripten, the engine's build folder under a key that holds what
// changes every object, neither restored nor kept where the caller asks for a build from scratch.
const engineJob = map(engine["runs"]);
const python = only(act, engineJob, "actions/setup-python");
if (!/^3\.(?:1\d|[2-9]\d)/.test(text(at(python, "with", "python-version"))))
  problems.push(`${act} names no Python >= 3.10`);
const engineCache = only(act, engineJob, cacheUse, "inputs.cache == 'true'");
same(
  act,
  "the engine cache key",
  at(engineCache, "with", "key"),
  "engine-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('lean-toolchain', 'tools/wasm.lock', 'tools/wasm/**', 'FvtraceWasm/**', 'WasmMain.lean') }}",
);
same(
  act,
  "the engine cache's paths",
  text(at(engineCache, "with", "path"))
    .trim()
    .split("\n"),
  [".lake/build/wasm/*", "!.lake/build/wasm/download"],
);
only(
  act,
  engineJob,
  "rm -rf .lake/build/wasm",
  "inputs.cache == 'true' && steps.engine-cache.outputs.cache-hit != 'true'",
);
same(act, "the engine cache's id", engineCache["id"], "engine-cache");

// build.yml: every platform a release serves, on a runner of that platform: built, tested, packaged.
/** @param {string} file @param {Map} j @returns {Record<string, string>} */
const targets = (file, j) => {
  same(file, "runs-on", j["runs-on"], "${{ matrix.os }}");
  same(file, "TARGET", at(j, "env", "TARGET"), "${{ matrix.target }}");
  const rows = list(at(j, "strategy", "matrix", "include")).map(map);
  return Object.fromEntries(rows.map((r) => [text(r["target"]), text(r["os"])]));
};
/** @type {Record<string, RegExp>} */
const runner = {
  "linux-x86_64": /^ubuntu-[\d.]+$/,
  "linux-arm64": /^ubuntu-[\d.]+-arm$/,
  "macos-arm64": /^macos-\d+$/,
  "windows-x86_64": /^windows-\d+$/,
};
const buildJob = map(at(build, "jobs", "build"));
const installed = map(at(release, "jobs", "installed"));
for (const [file, j] of [
  [wf("build"), buildJob],
  [wf("release"), installed],
]) {
  const found = targets(text(file), map(j));
  same(text(file), "targets", Object.keys(found).toSorted(), Object.keys(runner).toSorted());
  for (const [target, os] of Object.entries(found))
    if (!runner[target]?.test(os)) problems.push(`${text(file)} runs ${target} on ${os}`);
}
const buildPrep = only(wf("build"), buildJob, enginePath);
same(
  wf("build"),
  "the engine cache switch",
  at(buildPrep, "with", "cache"),
  "${{ !inputs.release && github.event_name != 'schedule' }}",
);
const lakeBuild = only(wf("build"), buildJob, "lake build");
before(
  wf("build"),
  buildJob,
  buildPrep,
  lakeBuild,
  "builds without the page-engine step before it",
);
only(wf("build"), buildJob, "lake test");
only(wf("build"), buildJob, 'bash tools/release.sh package "$TARGET"');
only(
  wf("build"),
  buildJob,
  'echo "MACOSX_DEPLOYMENT_TARGET=$(sed -n \'s/^macos_min=//p\' tools/release.sh)" >> "$GITHUB_ENV"',
  "runner.os == 'macOS'",
);

// release.yml: a tag publishes, a ci/release-* branch runs the same without publishing, a manual run
// checks a published release again; what is published = build.yml's archives, each then checked on
// the platform it serves (macOS: the oldest one the release supports).
same(wf("release"), "on.push", at(release, "on", "push"), {
  tags: ["v*"],
  branches: ["ci/release-*"],
});
same(wf("release"), "job build", at(release, "jobs", "build"), {
  if: "github.event_name != 'workflow_dispatch'",
  uses: `$/${wf("build")}`,
  with: { release: true },
});
const publish = map(at(release, "jobs", "publish"));
same(wf("release"), "publish needs", publish["needs"], "build");
same(wf("release"), "publish's condition", publish["if"], "github.ref_type == 'tag'");
const script = steps(publish)
  .map((s) => text(s["run"]))
  .join("\n");
if (
  !/gh run list [^|]*--workflow gate --branch main [^|]*--commit "\$GITHUB_SHA" --status success /.test(
    script.replaceAll("\\\n", " ").replaceAll(/ +/g, " "),
  )
)
  problems.push(`${wf("release")} publishes without a green gate on main`);
const archives = Object.keys(runner).map(
  (t) => `${t}.${t.startsWith("windows-") ? "zip" : "tar.gz"}`,
);
same(
  wf("release"),
  "the published archives",
  (/for a in ([^;]*); do/.exec(script)?.[1] ?? "").split(" ").toSorted(),
  archives.toSorted(),
);
const floor = scriptValue("tools/release.sh", "macos_min").replace(/\.0$/, "");
same(
  wf("release"),
  "the runner of macos-arm64",
  targets(wf("release"), installed)["macos-arm64"],
  `macos-${floor}`,
);
if (
  !steps(installed).some((s) =>
    text(s["run"])
      .split("\n")
      .some((l) => l.trim() === 'bash tools/release.sh check dist "$TARGET" "$version"'),
  )
)
  problems.push(`${wf("release")} checks no installed archive`);

// fuzz.yml: every target of tools/fuzz.sh, daily.
const campaign = map(at(fuzz, "jobs", "campaign"));
same(
  wf("fuzz"),
  "targets",
  at(campaign, "strategy", "matrix", "target"),
  scriptValue("tools/fuzz.sh", "targets").split(" "),
);
same(wf("fuzz"), "TARGET", at(campaign, "env", "TARGET"), "${{ matrix.target }}");
same(wf("fuzz"), "the campaign's seconds", at(campaign, "env", "FUZZ_SECONDS"), 600);
only(wf("fuzz"), campaign, 'bash tools/fuzz.sh run "$TARGET" "$FUZZ_SECONDS"');
if (!list(at(fuzz, "on", "schedule")).length) problems.push(`${wf("fuzz")} runs on no schedule`);
same(wf("fuzz"), "on.push.branches", at(fuzz, "on", "push", "branches"), ["ci/fuzz-**"]);

// Every other condition: a check that a condition turns off is left unrun, and nothing else says so.
// (The build + publish jobs' are compared above, as are those of the steps that `only` finds.)
same(
  "the workflows",
  "the list of conditions",
  jobs.flatMap(([file, name, j]) =>
    [j, ...steps(j)]
      .filter((part) => part["if"] !== undefined && !compared.has(part))
      .map((part) => `${file}: ${labelled(name, j, part)}: ${text(part["if"])}`),
  ),
  [
    `${wf("gate")}: job gate, step "Install the browser": matrix.shard == 'e2e'`,
    `${wf("build")}: job build, step "Select the C compiler": runner.os == 'Windows'`,
    `${wf("build")}: job build, step "Keep the archive for the release": inputs.release`,
    `${wf("release")}: job build: github.event_name != 'workflow_dispatch'`,
    `${wf("release")}: job publish: github.ref_type == 'tag'`,
    `${wf("release")}: job installed: \${{ !cancelled() && (github.event_name == 'workflow_dispatch' || (needs.build.result == 'success' && needs.publish.result != 'failure')) }}`,
    `${wf("release")}: job installed, step "Require a release tag": github.event_name == 'workflow_dispatch'`,
    `${wf("release")}: job installed, step "Download the archive from the release": env.TAG != ''`,
    `${wf("release")}: job installed, step "Download the archive from the build": env.TAG == ''`,
    `${wf("fuzz")}: job campaign, step "Keep the crash input": failure()`,
    `${wf("codeql")}: job analyze, step "Install the Lean toolchain named in lean-toolchain": matrix.language == 'c-cpp'`,
    `${wf("codeql")}: job analyze, step "Build the FFI shims + the page engine bridge": matrix.language == 'c-cpp'`,
  ],
);

for (const p of problems) console.error(`fanout: ${p}`);
process.exit(problems.length ? 1 : 0);
