---
id: "FIX.1223"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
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
- A test builds two throwaway stores with a shared bare origin and proves all three (no network, seconds).

## Validation

New Python test with temporary git repositories (tests/test_status_store_sync.py or the store's existing test module); `python3 -m unittest` on it; no board service restart needed beyond the next sync.

## Decisions and evidence

- 2026-12-17 11:50, the Coordinator: repaired by a union of the event lines, origin merged with -s ours after checking all its lines were present, pushed; inbox and brief read cleanly again.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: union merge attribute + abort on conflict + commit refusal, with the two-store test
Blockers / unverified: whether the board service's own checkout needs `git config merge.union` set (a builtin driver: `merge=union` needs no config)
