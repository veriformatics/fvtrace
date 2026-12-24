# MAINTAIN — deferred rows, tenth sweep

> "Work every `.agent/deferred.md` row in rank order until none remains that you can fund." (the queue body, its `Met when`: every row closed by its acceptance check in its own commit, recorded as blocked on the user with what it still owes, waiting on its unmet re-open trigger, or routed, and the full gate command passing on a clean working tree at the closing commit)

Session 2026-12-24, from 03:02 UTC. Gates = `bash tools/gate.sh` on vflab.

| row | commit | gate | outcome |
|---|---|---|---|
| betterleaks 2.0.3 (trigger met: 12-23 18:34 UTC) | c093dcd | full: rc 0, 141.7 s | closed: pinned; stage `secrets` clean rc 0, three plants rc 1 |
| `serve --port 80` (a find: a lead of `maintain-security-2.md`) | 89c8f5f | full: rc 0, 271.2 s | closed: on port 80 a served name counts without its number; page 421 → 200 in a live run |
| Renovate's blocked branches (a find) | 52a9ad5 | fast: rc 0, 242.9 s (text only) | closed: five stale branches deleted, the bot updates again |
| Windows: own files made at once (a find: this stack's first CI run) | f9c2c1b | full: rc 0, 340.6 s; CI 51505124863 (its child's) + 51502966416 (da09284, the same code before a comment's rewording): Windows green in both | closed: `Store.createNew` = one step; red 51501005269 (23 failures over 40 logs) → green |
| Renovate's 7-day floor for Node (a find: PR 10 came 6.5 days after the release) | e70b183 | full: rc 0, 296.6 s; CI 51505124863 seven jobs green | closed: 8 days for Node, whose release index gives a day without a time |
| Lean 4.37.1 | — | — | waits: 2026-12-24 13:53 UTC |
| Node toolchain | — | — | waits: 2026-12-28 19:12 UTC; stylelint 18.3.0 (12-30 12:19 UTC) added |
| Lean toolchain archive without a digest pin | — | — | waits: the next Lean toolchain bump = the 4.37.1 row |
| fvapi client | — | — | waits: fvapi's IMPLEMENT is parked until fvdep's closes, no stable contract |
| nixbox clamp | — | — | waits: the guard's log holds no clamp (`nixbox-clamp.md`); owed to the user: the charger check named there |
| data-folder writes in two steps | — | — | waits: the reference's release notes for Lean 4.37.0, 4.37.1 + 4.38.0 name no open by descriptor or without following links; Lean's source (GitHub code search) holds `O_NOFOLLOW` 0 times, `O_CLOEXEC` in 3 files (control) |
| close | this commit | full gate on vflab + CI gate + `main`'s run on the push (`.gate/ledger.tsv`, CI history) | this record |

Reds on the way: CI 51500115040 (35e42fe, an earlier form of this stack) Windows = `product`: the race above, in the code since 0a90bea, unreleased (Renovate PR 10's Windows job on the old `main`, 51498267338: the same three lines); 51501005269 Windows = `planted` (the new test on the old code); 51505124863's first macOS job got no runner = `flake`.
Renovate's open pull requests: 9 (betterleaks 2.0.3, red by design: one lock line alone) is superseded by c093dcd; 10 (Node 26.15.1) by the Node row's refresh.
`main` CI at orientation: the weekly `gate` run 50837511812 (2026-12-21) red = the Windows image without `unzip`, classified `gate` + fixed in 4e3000a; it stays listed until the next weekly run (2026-12-28).
Inferred, not shown: that a history rewrite renamed the author of Renovate's old commits (all commits of the repository carry that one author; the bot's closed PRs carry the bot's).
Left alone: `tools/fetch-tools.sh` accepts a non-https lock URL (the second lead of `maintain-security-2.md`): the sha256 decides, so no defect.
Rules upkeep: ops, ci, deps, lean, server, testing, examples, fast + renovate re-read; server.md (port 80), lean.md (`createNew`: one call decides), deps.md (Node's 8 days) + renovate.md (a branch read as edited) changed.
MAIN + two advisor calls (the port 80 fix before the close; the log fix): both sound; their finds (an unread part of the guard's log, a first search of release texts that only link out, uncredited tests, a docstring past what POSIX gives, Node's date) fixed in this stack. User rulings: none asked.
