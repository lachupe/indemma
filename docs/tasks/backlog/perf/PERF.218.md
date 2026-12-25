---
id: "PERF.218"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The next start's startup record holds facts_ms"}
topic_plan: "self"
fast_check: "fill_facts_wait_smoke"
deep_check: "none: two counters"
implementers: ["Performance", "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40"]
landed: "a3662e72931b 2026-12-25"
landed_work: "a3662e72931b"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# PERF.218 — Loading: the walls' facts on fewer worker threads, more rooms a batch, and their time in the log
## Goal and scope

Request: the user, 2026-12-25 (Performance session): "Why filling room tiles takes so long during loading? How may this be improved?" and, on baking the walls' facts: "Yes, align with bake session. It like had a plan for this. You part would be more to check if we really load the information in efficient way."
Outcome: the startup log tells how long the walls' facts take, first batch to last, so the laptop's share is measured instead of inferred and the baked table (PERF.108, Bake's) can be compared with it. The worker cap and the bigger batch this ticket began with are dropped: no measured gain. No change to what is drawn or to how it is made.
Depends on: none
Constraints: FIX.1609 (a step never waits for the workers; a batch is dropped only for a write the facts read); ADR 0464.

Fact and owner: `room_shell.facts`, unchanged (ShellFacts); only when and on how many threads it is made.

## Acceptance

- The startup record of `tiles` holds facts_ms, facts_batches and processors.
- Nothing else about the fill changes.

## Validation

Fast: `fill_facts_wait_smoke`. Deeper: none needed, two counters. The laptop's time is read from the next start's startup.jsonl.

## Decisions and evidence

- Notes: `storage/perf/bree-1225/wall-facts-reads.md`; probe branch `probe/baked-reads-1225` (never lands).
- The game's own pattern (one batch at a time, 512 rooms, pool of 14, three runs each): 3 workers 21.0 s, 4 17.8, 5 17.1, 7 21.2, 10 20.0, all 20.9; single runs differ by up to 12 s. More than about 4 threads bring nothing, fewer bring nothing measurable either.
- 128 against 512 rooms at 100 ms frames: 25-37 s against 18-28 s over seven runs, not conclusive (busy machine).
- Dropped on that evidence: branch `perf/wall-facts-workers-1225` (cap of 8, batches of 512), never to land. The independent review had asked for the proof.
- Each baked row is decoded about once (4 s of 28 on one thread); the cost is 1.77 million lookups and the combining, which PERF.108 removes.

## Handoff / resume

Updated: 2026-12-25
Commit: perf/wall-facts-time-1225
Implemented: RoomFill facts_ms and facts_batches; startup_watch writes them.
Validation: quick_gate --landing passed (5 of 5 tests, 12 Python modules) on the rented machine; the review (storage/perf/bree-1225/review-218.md) covered the counters in the dropped branch and found no fault in them
Next action: land
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
