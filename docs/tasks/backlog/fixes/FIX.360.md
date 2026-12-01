---
id: "FIX.360"
kind: "fix"
status: "open"
priority: "P2"
area: "tooling"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 6a8b887cd (2026-11-03) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.360 — sync_checkout skips the store pull after a land.sh --no-tests landing that changed the world pack
## Goal and scope

After release v landed with `tools/land.sh --no-tests`, `tools/sync_checkout.sh` said "store pull not needed" although the
landing changed data/store.json and the world pack. The user's checkout kept three old world files (found_land.json,
planes_faces.json, surface.json) and `tools/store.sh check` went NOT OK until sync_checkout was run again by hand.

sync_checkout decides the pull from a git diff between a remembered commit and HEAD (`matches '^data/store\.json$'`);
on that path the remembered commit was evidently already the new HEAD. The decision should come from the store manifest
against the checkout's files, not from which commits git thinks changed.

## Acceptance

- sync_checkout pulls whenever a file named in data/store.json is missing or differs from its recorded hash in the
  checkout, whatever path land.sh took (--gate, --no-tests) and whatever the remembered commit is.
- After any landing, `tools/store.sh check` on the user's checkout is OK without a second sync.

## Validation

Land a change to data/store.json with `land.sh --no-tests` (or simulate: sync with the remembered commit set to HEAD
while a store file is stale); sync_checkout pulls and the store check says OK.

## Decisions and evidence

Seen at release v (main 195d22930), 2026-11-03; a second `tools/sync_checkout.sh` pulled the files. The Coordinator asked
for the fix to key on the store manifest, not on whether tests ran.

## Handoff / resume

Updated: 2026-11-03
Commit: none
Implemented: none
Validation: none
Next action: make sync_checkout ask the store (e.g. a quick hash check) whether a pull is needed, keeping the git diff only as a shortcut for the other steps
Blockers / unverified: why the remembered commit equalled HEAD on the --no-tests path is not traced

## Done

2026-11-03. tools/sync_checkout.sh now pulls when `tools/store.sh check` (store_check.report: every file data/store.json
names against the checkout, by size/sum) finds a file missing or differing, whatever commit it remembers; the git diff
no longer decides the pull (it still drives native/import). Test: tests/test_landing.py
`test_pull_follows_the_files_not_the_git_diff` (no diff + stale file pulls; store.json diff + matching files does not);
test_remote_gate's store stub updated.

Why the remembered commit was already HEAD (not reproducible here, best reading of land.sh): land.sh passes
`--from=$old_main`, the shared checkout's HEAD just before its ff-merge. If that checkout's main was already moved to the
new commit by anything else first (another sync/`--to`, a pull, or an earlier land step), `git diff old..HEAD` is empty
and the pull was skipped. The in-worktree sync (`--from=$before_merge`) also runs before the push on every path, so the
final shared-checkout sync is the only one that matters, and it trusted history. With the file check this no longer matters.
