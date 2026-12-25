---
id: "PERF.218"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance"
verification: {"scenario": "The startup record tells facts_ms, and it is clearly shorter on the laptop"}
topic_plan: "self"
fast_check: "fill_facts_wait_smoke"
deep_check: "face_rows_smoke"
implementers: ["Performance", "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40"]
stage: "in-progress"
branch: "perf/wall-facts-workers-1225"
worktree: "mume3d-wallworkers"
assignment: {"session": "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40", "name": "Performance", "machine": "archalpha", "worktree": "mume3d-wallworkers", "branch": "perf/wall-facts-workers-1225", "started": "2026-12-25T01:33:14Z"}
---

# PERF.218 — Loading: the walls' facts on fewer worker threads, more rooms a batch, and their time in the log
## Goal and scope

Request: the user, 2026-12-25 (Performance session): "Why filling room tiles takes so long during loading? How may this be improved?" and, on baking the walls' facts: "Yes, align with bake session. It like had a plan for this. You part would be more to check if we really load the information in efficient way."
Outcome: until the bake writes the finished walls (PERF.108, Bake's), the game works them out on at most half the processors (eight at the most) and 512 rooms a batch; the startup log tells how long that took. No change to what is drawn. Not here: the baked table and its reader (PERF.108).
Depends on: none
Constraints: FIX.1609 (a step never waits for the workers; a batch is dropped only for a write the facts read); ADR 0464.

Fact and owner: `room_shell.facts`, unchanged (ShellFacts); only when and on how many threads it is made.

## Acceptance

- The walls' facts run on at most half the processors, never more than eight, in batches of 512 rooms.
- A step of the fill still does not wait for the workers, and a find while a batch is out leaves nothing stale.
- The startup record of `tiles` holds facts_ms, facts_batches and facts_workers.
- On the user's laptop facts_ms is clearly under the ~100 s inferred for the start of 12-25 01:38.

## Validation

Fast: `fill_facts_wait_smoke`. Deeper: `face_rows_smoke` (the real map's fill to its end). The laptop time is read from the next start's startup.jsonl.

## Decisions and evidence

- Measured, rented machine (busy, times rough): notes `storage/perf/bree-1225/wall-facts-reads.md`, probe branch `probe/baked-reads-1225` (never lands).
  One batch at a time: 8 workers 10-12 s, 16 20-22 s, all 32 25-49 s. Pool of 14 in frames: best 12-16 s, all 20-24 s.
- Each baked row is decoded about once (4 s of 27 on one thread); the cost is 1.77 million lookups and the combining.
- The worker cap and the batch size are this session's choice, not the user's.
- Unproven: that 128 rooms a frame cost the laptop time at its ~195 ms frames (at least 235 frames by arithmetic).

## Handoff / resume

Updated: 2026-12-25
Commit: perf/wall-facts-workers-1225
Implemented: FanOut.start takes a worker count, FanOut.half; RoomFill one batch size, facts_ms, facts_batches; startup_watch writes them.
Validation: running
Next action: independent review, then hand over
Blockers / unverified: the gain on the laptop
