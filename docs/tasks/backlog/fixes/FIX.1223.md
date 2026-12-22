---
id: "FIX.1223"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "93a0a91cb729 2026-12-17"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
review: {"reviewer": "independent reviewer (not named)", "day": "2026-12-17", "sha": "ae6d4e180e", "verdict": "land", "check": ["test_status_store.py"], "source": "<storage>/ticket-analysis-1216/refresh-order-1223-review.md; the first part in landing-bugs-1224-1223-review.md", "landed": "93a0a91cb729 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1223 — Status board store: a conflicted pull --rebase in append() is left in progress and commit() commits the conflict markers into the event log
## Goal and scope

Request: found 2026-12-17 by mume-50 when `tools/status.py wait` died twice with JSONDecodeError at char 0; the Coordinator repaired the store by hand at 11:50 and asked for this ticket ("Yes, please file the root-cause ticket").
Outcome: the board store (`<storage>`-side checkout `mume3d-status`, the board's git store) can never hold a half-done rebase or a committed conflict marker. Two causes, both in `tools/status_store.py`: (1) `sync`/push (lines ~181 and ~185) run `git pull -q --rebase origin main`; on a conflict between two machines' appends to one `events/<machine>/<day>.jsonl` the rebase stays in progress and nothing aborts it; (2) `commit()` (line ~124) runs `git commit -q -m MESSAGE -- PATH`, which commits the working file even mid-rebase, so the next append committed the markers (commit a406bb8cf, events/archalpha/2026-12-17.jsonl lines 2044-2055) and pushed them. Every reader (`read_events()` json.loads per line) then crashed: wait, inbox, comms, brief.
Depends on: none
Constraints: ADR 0366/0368 (the board is the one channel); principle 1: remove the class at its source (no try/except around json.loads in the reader, which would hide lost events).

Fact and owner: the board store's write path, `tools/status_store.py` (append, commit, sync).

## Acceptance

- Two stores appending to the same day's event file and syncing in either order end with every event line of both, no marker line, no rebase in progress (a union merge for `events/**/*.jsonl` through `.gitattributes`, or the same result by rule).
- A pull that still conflicts is aborted (`rebase --abort`) and the append reports the failure; the store is left on a branch with no rebase state.
- `commit()` refuses to commit while a rebase or merge is in progress.
- A reader that meets a line that is not an event names the file and the line number (not a bare JSONDecodeError);
  it still fails, nothing is skipped (added at the Coordinator's request, 2026-12-17).
- A test builds two throwaway stores with a shared bare origin and proves all three (no network, seconds).

## Validation

New Python test with temporary git repositories (tests/test_status_store_sync.py or the store's existing test module); `python3 -m unittest` on it; no board service restart needed beyond the next sync.

## Decisions and evidence

- 2026-12-17 11:50, the Coordinator: repaired by a union of the event lines, origin merged with -s ours after checking all its lines were present, pushed; inbox and brief read cleanly again.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: branch fix/1223-store-union-1217
Implemented: `tools/status_store.py` has one `pull()` (sync and status_wake's pull_if_stale both use it): it writes
`events/**/*.jsonl merge=union` into the checkout's own `.git/info/attributes` (builtin driver, no config, no commit;
every existing checkout gets it at its next sync), aborts a stale rebase/merge left by a killed run, pulls with
--rebase, and if anything is still in progress or unmerged it runs `rebase --abort` and sync returns False with the
reason. `append()`, `put_machine()` and `commit()` raise `Unsettled` while a rebase/merge/cherry-pick is in progress or
paths are unmerged, before any line is written. `read_events()` raises `BadEvent` ("<file>:<line>: not an event line").
Validation: tests/test_status_store.py: two clones writing one machine's day file, synced in either order, both end with
every line, no marker, no rebase state, on main; a snapshot conflict (machines/<m>.json) is undone and reported with
HEAD unchanged; append/commit/put_machine refuse mid-rebase and sync then settles it; a marker line is named by file
and line. Without union_merge the two order tests fail; without the refusal the mid-rebase test fails.
Next action: land
Blockers / unverified: a conflict on machines/<machine>.json (two checkouts using one machine name) is undone and
reported on every sync, never merged: such a store needs its own machine name (INDEMMA_MACHINE).

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: ae6d4e180e. It contains the landed commit 93a0a91cb7. Verdict: LAND. Original: <storage>/ticket-analysis-1216/refresh-order-1223-review.md.

## Independent review 2026-12-17 · ae6d4e180e · independent reviewer (not named)

- reviewer: independent reviewer (not named)
- day: 2026-12-17
- sha: ae6d4e180e
- verdict: land
- check: test_status_store.py
- source: <storage>/ticket-analysis-1216/refresh-order-1223-review.md; the first part in landing-bugs-1224-1223-review.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
