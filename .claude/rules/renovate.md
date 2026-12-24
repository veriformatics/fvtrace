---
paths:
  - "renovate.json"
  - "tests/renovate/**"
  - "tools/renovate.sh"
---

# Renovate config

- Gate `js-test` (`tests/renovate/`) holds what a static read decides: each custom manager extracts every pin of its file whole (name, version, repository; under JS `RegExp`), every regex keeps to the grammar that JS + RE2 read alike (the hosted app compiles with RE2; lookaround, backreferences, possessives, `[]`, escapes such as `\cK`, counts above 1000 are refused by name), `minimumReleaseAge` at least 7 days wherever it is set (`deps.md`); probe `renovate`. `package.json` `engines.node`, which Renovate leaves alone = a range that every locked package admits (`tests/deps/`, probe `engines`).
- Option validity = `bash tools/renovate.sh check`, recorded rc 0 in the commit body of each `renovate.json` edit: Renovate's validator, strict, at its newest release at least 7 days old (`deps.md`), regexes under RE2 (the script fails on the "RE2 not usable" fallback). It stays out of the gate: the validator = Renovate's whole package tree (hundreds of packages + a native build) fetched per run, for a file edited a few times a year.
- What Renovate would propose (a packageRules change's effect) = `bash tools/renovate.sh lookup <managers>` (comma list, e.g. `regex,npm`): a local dry-run lookup under Node 24 (Renovate refuses 26), GitHub lookups need `GITHUB_COM_TOKEN` = a read-only token (fine-grained, public repositories; never `gh auth token`, whose scopes write, since the token reaches a third-party package), else they report `github-token-required`; prints the "packageFiles with updates" record, rc 1 without one.
- A `renovate/*` branch whose tip commit carries another author than the bot (a history rewrite that renames authors, a commit by hand) reads as edited: the bot leaves the branch as it is, so that update stays blocked ("PR Edited (Blocked)" on its Dependency Dashboard, issue 3, and nowhere in the tree) → its content in `main` or obsolete: delete the branch, then tick the dashboard's last box (a run ends within about 2 min).
