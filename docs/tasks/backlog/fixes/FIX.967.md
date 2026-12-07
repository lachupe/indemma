---
id: "FIX.967"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ef01dc618970 2026-12-07"
stage: "shots"
stage_note: "landed 2026-12-07, test-only: python3 tools/verify_tickets.py prove FIX.967 (no pictures)"
prove_by: "test_jobs_wait.py"
---

# FIX.967 — Hand-written until/grep wait loops match each other's job names and deadlock two gates
## Goal and scope

Seen on the arch machine 2026-12-06: two recorded jobs each waited for "a quiet machine" with a hand-written loop over `tools/job.sh list`, and each loop counted the other as noise, so neither ever started.
- `g47d` (PERF.47 regate): `until ! tools/job.sh list | grep " RUNNING " | grep -v g47d | grep -qE "package|land|bake|gate" && load < 8; do sleep 30; done; quick_gate ...`. The name `voices542-gate2` matches `gate`.
- `voices542-gate2` (FEAT.542 gate, `<storage>/voices542/gate.sh`): `quiet()` refuses any RUNNING job other than voices542 matching `gate|land|package|bake|g[0-9]|perf|ceiling|import`. The name `g47d` matches `g[0-9]`.
They waited 91 and 64 minutes until the user approved stopping voices542-gate2 (pid, SIGTERM). The same family as the 2026-11-14 `pgrep -f` waiters that tools/wait_for.sh was written to end: a wait decided by matching names instead of by a record.

Root cause: there is no one way to say "start this job when the machine is free"; every session writes its own until/grep loop over job names, with its own list of words, and two such loops can each wait for the other forever. The fix is one owner of "may this job start now": a queue in tools/job.sh (for example `tools/job.sh start --when-free NAME -- CMD`) that orders waiting jobs first come first served by their record, never by a name match, and honours the machine's slots (tools/machine.sh) and the existing load and memory checks; a waiting job is shown as WAITING with its place. Then the hand-written loops are forbidden: job.sh refuses a command that loops over `job.sh list`, and the docs (manual tests-and-gates, landing, the gate skill) say the one way.

Fact and owner: new: machine.job_start (when a recorded job may start on a machine), owner tools/lib/job.sh; the building branch adds the facts.json row.

## Acceptance

- Two jobs started with the queue at once, each a gate, both run one after the other; neither waits on the other's name (a rule test with made records).
- A job whose holder died without a status does not block the queue (the record says FAILED, as wait_for.sh does).
- `tools/job.sh start` refuses a command that polls `job.sh list` in a loop; the manual and skills show only the queue.

## Validation

Rule tests on made job records (two waiters, a dead holder, slot limits); quick_gate.

## Decisions and evidence

Filed by the Sounds+Spells track lead at the coordinator's request, 2026-12-06; the user approved stopping voices542-gate2 ("Yes, stop it"). AGENTS.md Verify: wait for a job only on its record.

## Handoff / resume

Updated: 2026-12-07 CET (arch worker)
Commit: branch fix/job-queue-when-free
Implemented: `tools/job.sh run|start --when-free NAME -- CMD`. The job is recorded as usual. It then waits in
`<storage>/jobs/queue/` (one file per waiter: a nanosecond ticket, its pid and kernel start, `waiting` or `running`) until
it is the first live waiter, no package runs (`godot_slot.sh --package-status`) and memory pressure is low (`pressure_ok`).
Order is first come, first served by the ticket, never by name. A waiter whose pid died is dropped when the queue is read.
The entry goes when the job ends (job_end). `job.sh list` shows a waiter as `WAITING place/total`. `job.sh run|start`
refuses a command that loops (until/while) over `job.sh list` and names --when-free. Docs: manual store-and-machine "Jobs",
skill indemma-store-and-machine step 5. Facts row machine.job_start (owner tools/lib/job.sh:job_queue_free).
Validation: tests/test_jobs_wait.py WhenFree, 3 new rule tests on made records: g47d and voices542-gate2 started together run
one after the other in order, the second listed `WAITING 2/2`; a dead holder's entry does not block and is removed; the
loop is refused with exit 2 and no record. The module passes (17 tests). Gate below.
Next action: land. The godot_slot slots already bound Godot work inside a queued job, so the queue runs one queued job at a
time (a second slot-sized rule was not added).
Blockers / unverified: none.
