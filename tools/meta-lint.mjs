// Shape checks on the repo's own instruction + state files that spec-lint (the shared template's
// copy) leaves: rule frontmatter = `paths:` + quoted globs alone, each matching a tracked file;
// every path `.agent/spec.md` Artifacts + the rules name exists; each `.agent/deferred.md` entry
// carries its acceptance check; `units.md` keeps its audit sections + a filled row per unit; rules +
// state files stay off three signs that cost several tokens; each retired prototype's tag exists and
// no prototype tree stays tracked; each Lean test suite is reached from Tests.lean. rc 1 + one line
// per problem. Run by gate stage `spec`.
import { execFileSync } from "node:child_process";
import { readFileSync, readdirSync } from "node:fs";
import { matchesGlob } from "node:path";

const git = (/** @type {string[]} */ args) =>
  execFileSync("git", args, { encoding: "utf8" }).split("\n").filter(Boolean);
const files = git(["ls-files"]);
const basenames = new Set(files.map((f) => f.slice(f.lastIndexOf("/") + 1)));
const extension = (/** @type {string} */ name) => /\.(\w+)$/.exec(name)?.[1] ?? "";
const extensions = new Set(files.map(extension).filter(Boolean));
/** A text file's content without a BOM, its lines ended by a line feed alone. */
const read = (/** @type {string} */ file) =>
  readFileSync(file, "utf8")
    .replace(/^\uFEFF/, "")
    .replaceAll("\r\n", "\n");
const tracked = (/** @type {string} */ glob) =>
  files.some((f) => f === glob || matchesGlob(f, glob.endsWith("/") ? `${glob}**` : glob));
/** @type {string[]} */
const problems = [];

const rules = readdirSync(".claude/rules")
  .filter((n) => n.endsWith(".md"))
  .map((n) => `.claude/rules/${n}`)
  .toSorted();

// Rules: CC reads `paths:` alone; a richer YAML would need a parser the toolchain lacks, so any
// other shape fails here. Globs are quoted (a leading `*` or `{` would start a YAML alias or map).
for (const file of rules) {
  const lines = read(file).split("\n");
  if (lines[0] !== "---") continue;
  const end = lines.indexOf("---", 1);
  if (end < 0) {
    problems.push(`${file}: frontmatter never closes (---)`);
    continue;
  }
  if (lines[1] !== "paths:" || end < 3)
    problems.push(`${file}:2: frontmatter must be paths: + a list`);
  for (const [i, line] of lines.slice(2, end).entries()) {
    const m = /^ {2}- "([^"\\]+)"$/.exec(line);
    if (!m?.[1]) problems.push(`${file}:${i + 3}: not a quoted glob: ${line}`);
    else if (!tracked(m[1])) problems.push(`${file}:${i + 3}: "${m[1]}" matches no tracked file`);
  }
}

/** A Markdown file's `## ` sections by name, fences read as spec-lint reads them (a `## ` line
 * inside a fence would otherwise end its section, leaving the rest unchecked): 3 or more
 * backticks or tildes after ≤ 3 spaces open one (a backtick opener's info string holds no backtick); a line of
 * the opener's character alone, at least as long, closes it.
 * @param {string} text */
const sections = (text) => {
  /** @type {Map<string, string[]>} */
  const out = new Map();
  let name = "";
  let fence = "";
  let size = 0;
  for (const line of text.split("\n")) {
    const t = line.replace(/^ {0,3}/, "");
    const c = t[0] ?? "";
    let n = 0;
    if (c === "`" || c === "~") while (t[n] === c) n++;
    if (fence) {
      if (c === fence && n >= size && /^[ \t]*$/.test(t.slice(n))) fence = "";
    } else if (n >= 3 && (c === "~" || !t.slice(n).includes("`"))) {
      fence = c;
      size = n;
    } else if (line.startsWith("## ")) {
      name = line.slice(3).replace(/[ \t]+$/, "");
      out.set(name, out.get(name) ?? []);
      continue;
    }
    out.get(name)?.push(line);
  }
  return out;
};

const spec = read(".agent/spec.md");
// Repo paths in backticks: a token under a tracked top-level entry; in Artifacts also a bare file
// name or folder of a kind this repo tracks (a missing root file, a misspelled folder). A
// `<placeholder>` + a Lean module without its `.lean` name no missing file; commands, flags, hosts +
// built outputs fall outside.
const tops = new Set(files.map((f) => f.split("/")[0] ?? ""));
/** @param {string} where @param {string} text @param {(token: string) => boolean} bare */
const paths = (where, text, bare) => {
  for (const [, token = ""] of text.matchAll(/`([^`\s<>]+)`/g))
    if (
      ((/[/.]/.test(token) && tops.has(token.split("/")[0] ?? "")) || bare(token)) &&
      !tracked(token) &&
      !tracked(`${token}.lean`)
    )
      problems.push(`${where}: ${token} matches no tracked file`);
};
paths(
  ".agent/spec.md Artifacts",
  (sections(spec).get("Artifacts") ?? []).join("\n"),
  (t) => (extensions.has(extension(t)) || t.endsWith("/")) && !basenames.has(t),
);
for (const rule of rules) paths(rule, read(rule), () => false);

// CLAUDE.md Authoring: signs that cost one token.
const units = read(".agent/contracts/units.md");
for (const file of [
  ...rules,
  ".agent/spec.md",
  ".agent/deferred.md",
  ".agent/contracts/kernel.md",
  ".agent/contracts/units.md",
])
  for (const [i, line] of read(file).split("\n").entries())
    if (/[⇒≥≈]/.test(line)) problems.push(`${file}:${i + 1}: a sign that costs several tokens`);

// units.md: each unit row fills its four cells; the audit + mutation credit that rules point to stay.
for (const [i, line] of units.split("\n").entries())
  if (
    line.startsWith("|") &&
    line
      .split(/(?<!\\)\|/)
      .slice(1, 5)
      .some((cell) => cell.trim() === "")
  )
    problems.push(`.agent/contracts/units.md:${i + 1}: an empty cell`);
for (const heading of ["Property-test audit", "Mutation credit"])
  if (
    ![...sections(units)].some(
      ([name, body]) => name.startsWith(heading) && body.some((l) => l.startsWith("| ")),
    )
  )
    problems.push(`.agent/contracts/units.md: no table under "## ${heading}"`);

// Retired prototypes live in their tags alone (on origin). A clone holding none of them (a fetch
// without tags) skips the check; one holding any must hold every named tag.
const held = git(["tag", "--list", "prototype-*"]);
if (held.length === 0)
  console.log("meta-lint: no prototype-* tags in this clone; tag check skipped");
else
  for (const tag of new Set(
    [...spec.matchAll(/tag `(prototype-[a-z0-9-]+)`/g)].map((m) => m[1] ?? ""),
  ))
    if (!held.includes(tag)) problems.push(`.agent/spec.md: tag ${tag} does not exist`);
for (const f of files.filter((p) => p.startsWith("prototype/")).slice(0, 1))
  problems.push(`${f}: a retired prototype tree stays tracked (its tag holds it)`);

// Deferred entries: a top-level `- ` item + its indented lines; each names its acceptance check.
const deferred = read(".agent/deferred.md").split(/^(?=\S)/m);
for (const entry of deferred.filter((e) => e.startsWith("- ")))
  if (!/Acceptance:\s*\S/.test(entry))
    problems.push(`.agent/deferred.md: no "Acceptance:" in "${entry.slice(2, 62)}…"`);

// Lean suites: each `def X : TestM Unit` under Tests/ is reached from Tests.lean, by `Tests.<File>.X`
// there or by name from a reached suite of its own file; an unregistered one would never run.
const named = (/** @type {string} */ text, /** @type {string} */ suite) =>
  new RegExp(`(?<![\\w.'])${suite}(?![\\w'])`).test(text);
const registry = readFileSync("Tests.lean", "utf8").replaceAll(/--.*$/gm, "");
for (const name of readdirSync("Tests")
  .filter((n) => n.endsWith(".lean"))
  .toSorted()) {
  /** @type {Map<string, string>} */
  const suites = new Map();
  for (const block of readFileSync(`Tests/${name}`, "utf8").split(/^(?=\S)/m)) {
    const m =
      /^(?:(?:private|protected|partial|noncomputable) )*def ([\w']+)\s*:\s*TestM Unit\b/.exec(
        block,
      );
    if (m?.[1]) suites.set(m[1], block.slice(m[0].length));
  }
  const module = `Tests.${name.slice(0, -5)}`;
  const reached = new Set([...suites.keys()].filter((s) => named(registry, `${module}.${s}`)));
  for (const s of reached)
    for (const t of suites.keys()) if (named(suites.get(s) ?? "", t)) reached.add(t);
  for (const s of suites.keys())
    if (!reached.has(s)) problems.push(`Tests/${name}: no suite of Tests.lean runs ${s}`);
}

for (const p of problems) console.error(`meta-lint: ${p}`);
process.exit(problems.length ? 1 : 0);
