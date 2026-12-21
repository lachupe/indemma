---
id: "FEAT.591"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.591 — Godot slots in lanes by kind of work (tests, screenshots, bake, landing), each with its own queue
## Goal and scope

Proposed, not decided by the user yet. Today every kind of work that runs Godot (tests, screenshots, imports, bake
steps) takes from one pool of slots with one queue, first come first served, and memory decides how many really run;
one slot is reserved for a running landing package; the `--when-free` job queue runs one whole gate at a time. The
user, 2026-12-09, looking at the status page: "The jobs on the archalpha screen - are there no specific slots for
tests, bake, screenshots? Like really slots and queue for each?"

Wanted: lanes by kind of work, each with its own limit and its own queue (for example tests, screenshots, bake,
landing), set per machine in `machine.conf`; memory stays the gate above all lanes. The status page shows each lane:
running, waiting, the longest wait. One kind can then no longer starve another, and a stall stays in its lane
(FIX.1037).

Owned paths: `tools/godot_slot.sh`, `tools/machine.sh`, `tools/job.sh`, the snapshot of `tools/status.py`.

Fact and owner: new with the build: the lanes and their limits (owner: `tools/machine.sh`, read by `tools/godot_slot.sh`).

## Acceptance

- Each lane has its limit and queue; a full lane does not hold a command of another lane while memory allows it.
- A landing package keeps its reserved capacity.
- The status page shows running and waiting per lane.

## Validation

tests for the slot tool with two lanes; one day on the test machine with the waits per lane compared with today's
runs log.

## Decisions and evidence

- Needs the user's decision on the lanes and their sizes before any code.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: see Goal and scope
Blockers / unverified: no landing-tool change while packages run (the coordinator, 2026-12-09)

## Refresh 2026-12-22

Slice 1 landed on 2026-12-10 (2076b3e4dc): a waiter that fits starts past one the memory rule refuses. FIX.1310 (slots count memory) is changing the same place now; look at the lanes again after it.
