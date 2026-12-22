// Shape checks on the repo's own instruction + state files that spec-lint (the shared template's
// copy) leaves: rule frontmatter = `paths:` + quoted globs alone, each matching a tracked file;
// every path `.agent/spec.md` Artifacts names exists; each `.agent/deferred.md` entry carries its
// acceptance check; each retired prototype's tag exists and no prototype tree stays tracked.
// rc 1 + one line per problem. Run by gate stage `spec`.
import { execFileSync } from "node:child_process";
import { readFileSync, readdirSync } from "node:fs";
import { matchesGlob } from "node:path";

const git = (/** @type {string[]} */ args) =>
  execFileSync("git", args, { encoding: "utf8" }).split("\n").filter(Boolean);
const files = git(["ls-files"]);
const tracked = (/** @type {string} */ glob) =>
  files.some((f) => f === glob || matchesGlob(f, glob.endsWith("/") ? `${glob}**` : glob));
/** @type {string[]} */
const problems = [];

// Rules: CC reads `paths:` alone; a richer YAML would need a parser the toolchain lacks, so any
// other shape fails here. Globs are quoted (a leading `*` or `{` would start a YAML alias or map).
for (const name of readdirSync(".claude/rules")
  .filter((n) => n.endsWith(".md"))
  .toSorted()) {
  const file = `.claude/rules/${name}`;
  const lines = readFileSync(file, "utf8").split("\n");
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
  for (const raw of text.replace(/^\uFEFF/, "").split("\n")) {
    const line = raw.replace(/\r$/, "");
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

const spec = readFileSync(".agent/spec.md", "utf8");
// Artifacts: a backticked token with a `/` or a `.` whose first segment is a tracked top-level
// entry = a repo path (commands, flags, hosts + built outputs fall outside).
const artifacts = (sections(spec).get("Artifacts") ?? []).join("\n");
const tops = new Set(files.map((f) => f.split("/")[0] ?? ""));
for (const [, token = ""] of artifacts.matchAll(/`([^`\s]+)`/g)) {
  const first = token.split("/")[0] ?? "";
  if (/[/.]/.test(token) && tops.has(first) && !tracked(token))
    problems.push(`.agent/spec.md Artifacts: ${token} matches no tracked file`);
}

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
const deferred = readFileSync(".agent/deferred.md", "utf8")
  .split(/^(?=- )/m)
  .slice(1);
for (const entry of deferred)
  if (!/Acceptance:/.test(entry))
    problems.push(`.agent/deferred.md: no "Acceptance:" in "${entry.slice(2, 62)}…"`);

for (const p of problems) console.error(`meta-lint: ${p}`);
process.exit(problems.length ? 1 : 0);
