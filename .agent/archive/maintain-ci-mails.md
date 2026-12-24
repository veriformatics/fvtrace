# MAINTAIN — CI mails (closed)

> By the way, I get so many emails about failed CI runs from Github for this project

Asked once (what to change). The user's ruling (the second account's handle left out):

> Option 1. Also do it for `<the user's own account>`. Also, I don't need the Issues, I won't check it anyway. If you need something for yourself then go ahead, but I don't need it and I wouldn't appreciate the additional clutter from receiving an Issue about this.

Option 1 = the e-mail for Actions notifications off in the account's settings (GitHub's side, outside the tree; the accounts + their state = `CLAUDE.local.md`). MAIN's reading: no job that opens an issue or mails anybody; a tool for agent sessions alone is allowed. MAIN alone: no teammate.

Count behind the request (run history; the mailbox unread): 34 failed or cancelled runs started by the repository account since 2026-11-16, 28 of them in the last three days = a macOS arm64 job without a runner 14 (+ 5 beside another cause), a check red on a `ci/*` commit 12, superseded runs 4, the Windows `unzip` loss 4 (fixed by 4e3000a).

| unit | commit | full gate | CI | outcome |
|---|---|---|---|---|
| `tools/ci-state.sh` + probe `ci_state` + the law line (`ops.md` CI gate) | this commit | vflab, a clean worktree at the commit, before its push | `main` on the push | per workflow, its newest completed run on `main` by push + by schedule; rc 1 names each one that is not green. Its first run named the weekly `gate` of 2026-12-21 (50837511812: the Windows Lean install, the `unzip` loss that 4e3000a fixed; on record, class `gate`), the other four green. Probe 5 of 5; five planted mutants of the script each turn a case red. |
