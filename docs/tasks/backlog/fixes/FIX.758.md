---
id: "FIX.758"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/tool-guards-1201"
stage_note: "no room to photograph; tests/code on main, nothing to look at: tick Done (shots-no-room-verdicts-1201)"
proven: "2ee3a12a30ec 2026-12-02 test_godot_slot.py"
---

# FIX.758 — godot_slot admits Godots by count x GODOT_SLOT_GB; capture Godots grow to ~7 GB; 2026-12-01 four parallel captures OOM-wedged arch 80 min
## Goal and scope

`tools/godot_slot.sh` admits Godots by count: the limit is min(GODOT_SLOTS, MemTotal / GODOT_SLOT_GB), and the free-memory
check (GODOT_SLOT_MEM_GB, 6) looks only at MemAvailable at the start. Off-screen capture Godots grow to about 7 GB, more
than GODOT_SLOT_GB (8 on the test machine, 4.5 by default) assumes for most jobs, and several start together while memory
is still free. On 2026-12-01 four parallel captures ran the test machine out of memory; it was wedged for 80 minutes
until a reboot (the coordinator's finding).

Owned paths: `tools/godot_slot.sh`, `tests/test_godot_slot.py`; callers that start captures (`tools/verify_capture.sh`,
`tools/verify_tickets.py`, `tools/gem_shots.py`) pass their job size.

## Acceptance

- Admission by memory, not count: a job starts only when MemAvailable minus a reserve (GODOT_SLOT_RESERVE_GB) covers its
  own size (GODOT_SLOT_JOB_GB: default GODOT_SLOT_GB; captures 7.5) plus the growth still to come of the slot jobs already
  running (their size less what they hold now).
- The kernel's OOM killer takes a slot's Godot before the desktop: slot commands and their children run with
  oom_score_adj 500. DONE on fix/tool-guards-1201 (GODOT_SLOT_OOM_ADJ, only ever raised; test
  `test_the_oom_killer_takes_a_slots_job_first`).
- A test with a fake /proc/meminfo (GODOT_SLOT_MEMINFO) shows a second big job waiting while the first one's growth is
  not yet covered.

## Validation

tests/test_godot_slot.py; quick_gate.sh plain. No live OOM reproduction.

## Decisions and evidence

- 2026-12-01: the coordinator's own finding after the test machine's out-of-memory reboot (four parallel captures).
- The oom_score_adj half landed first because it is small and stops the wedge (the kernel kills a Godot); the admission
  half changes the slot's core loop and needs its own test design.

## Handoff / resume

Updated: 2026-12-01
Commit: fix/tool-guards-1201
Implemented: oom_score_adj 500 for slot jobs (tools/godot_slot.sh run()).
Validation: tests/test_godot_slot.py 42 passed on the test machine.
Next action: admission by MemAvailable minus a reserve with a per-job GB (captures 7.5).
Blockers / unverified: the admission half is not started.
