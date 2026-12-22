---
id: "FIX.423"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.423 — The horizon's job queue asks the pool about a finished task (Invalid Task ID, thousands of times in ground_audit_smoke)
## Goal and scope

While the far land is streamed, the engine prints "Invalid Task ID" (is_task_completed) from JobQueue.poll at
src/runtime/core/job_queue.gd:113 (called from MapHorizon.make_rooms), once a frame: 6781 times in ground_audit_smoke
(verifier run e76838d97, map/ground_audit_smoke.log, first right after "Built The Dwarven Halls"). A queued job that is not
held and not marked waited holds a task id the pool has already freed, so the game polls a dead id. Seen in no other test.
Likely path: MapHorizon.make_rooms drains the queue and polls again; a job whose first run of its key was waited by another
queue or by Workers.wait_first is asked about afterwards. Nothing is drawn wrong; the log is flooded and a freed id could
one day be reused by another task. Owned paths: src/runtime/core/job_queue.gd, src/shared/core/workers.gd.

## Acceptance

- ground_audit_smoke prints no "Invalid Task ID".
- A job is never asked about after its task was waited for.

## Validation

ground_audit_smoke log has 0 "Invalid Task ID" lines; a synthetic test of JobQueue (run, drain, poll) with a key held behind a first run.

## Decisions and evidence

Found by fix/verifier-1109-rest; the real failure of that test was a separate stale FIX.44 check (removed).

## Handoff / resume

Updated: 2026-11-09
Commit: see branch fix/verifier-1109-rest
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: Root cause: a key's first-run task (Workers.FirstRun) is waited by another queue's drain() through Workers.wait_first, which freed the id but left the first queue's job (waited=false) to ask the pool about it every poll. Workers now records every task id it waits (wait() is idempotent, wait_first goes through it, is_done() answers waited-or-completed, forget() releases the record) and JobQueue.poll asks Workers.is_done and forgets the id when the job leaves the list. New check_first_run_waited_by_other_queue in tests/job_queue_smoke.gd.
Validation: job_queue_smoke, workers_smoke, horizon_smoke, ground_audit_smoke green via godot_slot; "Invalid Task ID" count 0 in the ground_audit_smoke, horizon_smoke and job_queue_smoke logs. quick_gate not run (gated with the next fix).
Next action: verifier confirms 0 "Invalid Task ID" in a full ground_audit_smoke log.
Blockers / unverified: none
