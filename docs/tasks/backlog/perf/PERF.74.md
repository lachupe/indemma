---
id: "PERF.74"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# PERF.74 — IoQueue.settle by path: a reader waits only for its own file's job
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

IoQueue.settle() (src/shared/core/io_queue.gd) flushes and waits for everything the writer holds (a 1 ms sleep loop on the
main thread), a 30,000-room database save included, before a reader reads its own small file: zone_scout.gd load_record (the
`scout` command, in play), profile_store.gd read_json and delete, live_capture.gd load_status, console_panel.gd load_history,
startup_monitor.gd typical_ms. Fix: settle(path) returns at once unless a job for that file waits or is being written; every
caller passes its file. Also the stores' save_file/flush/load_file waits (IoJob.wait_to_finish). Not built on
fix/main-thread-io: io_queue.gd and startup_monitor.gd are bake code inputs, the change needs a bake.

Fact and owner: none found

## Acceptance

- settle() takes a path; a reader of file A returns at once while a job for file B is queued or running.
- IoQueue's `thread_pause` count does not rise.

## Validation

tests/io_queue_smoke.gd: the writer held on another file, settle(path) returns; with a job for the path it waits.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L11, row 15. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures

## Closed (2026-12-17)

Done in commit 0c1c3228a2 (PERF.50: "path-scoped IoQueue settle"): `IoQueue.settle(path)` in src/runtime/core/io_queue.gd takes a path (`settle_path`) and no caller of the no-argument form is left in src/runtime or tools. Test: tests/io_queue_smoke.gd, "path-scoped read_text and settle do not wait on unrelated slow jobs", with a 350 ms job held on another file. The `thread_pause` count was not re-measured in this audit.
