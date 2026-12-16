---
id: "FIX.1196"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Cold start: no model read in flight more than 1 s past its own read time; first side wall within 2 s of first room geometry", "scenario": "The cause of the stall is shown in a log of the reads and the warm-up"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "A smoke runs KitLoad's reader while the RenderingServer is held and counts the files delivered"
deep_check: "The walls probe cold and warm on the test machine, before and after"
---

# FIX.1196 — Model reads stall behind the cold shader warm-up: walls appear 10 s after the room
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md).
Outcome: on a cold start, model reads finish at their own pace while the shader warm-up runs; the walls of the start
room come with its geometry. Find why the reads stall (KitLoad's threaded reader and its delivery, the warm-up's use of
the loader threads or of the RenderingServer, the view hold) and remove that cause. Excludes the warm-up's coverage and
compile time (PERF.18's session).
Depends on: none. Built together with PERF.127.
Constraints: ADR 0242 (the warm-up gate and the stamp stay), ADR 0404, ADR 0019 (remove the cause, no retry or timeout).

Fact and owner: model.stand_in is read by `src/runtime/render/kit_load.gd`; the read order is KitWarmer's. A new row is
added only if the fix moves who decides when a read is delivered.

## Acceptance

- On a cold start with the walls probe, no model file stays in flight more than 1 s past its own read time while the
  warm-up runs (study: 77 files for 7.5 s; alone ~0.3 s).
- The start room's first side wall comes within 2 s of its first room geometry (study: 30.3 s to 40.5 s cold).
- The cause is written in this ticket with the evidence that shows it.
- Unchanged: a warm start's times (study: 12.2 / 12.4 / 13.1 s) do not get worse; the warm-up's gate.

## Validation

- Fast: a smoke that runs KitLoad's reader while a stand-in for the warm-up holds the RenderingServer and counts the
  files delivered (counts and states, no timings).
- Deep: the study's walls probe (`<storage>/loading-1216/walls.gd`, `walls_run.sh`) cold and warm on the test
  machine, before and after; later PERF.130's tour line.

## Decisions and evidence

- Study, section 3 "How long walls take to appear today" and "Unsure": the stall is measured, its cause not proven.
- Decided by the user 2026-12-16 (accepted proposal): acceptance numbers as above.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: ticket only (records/loading-1216)
Implemented: nothing yet
Validation: none
Next action: build with PERF.127 on fix/loading-preload-1216
Blockers / unverified: none
