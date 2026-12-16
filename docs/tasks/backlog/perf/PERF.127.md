---
id: "PERF.127"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "0 kit, wall and model stand-ins after the Loading step and after a relocation; warm start at most 2 s longer", "scenario": "The start line shows Loading models N / M and both cache sizes; Play waits for a start room without stand-ins"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "Smokes on KitLoad's pin (never released) and MemoryBudget's two cache sizes (4-8 GB, under-requirement case)"
deep_check: "The walls probe cold and warm, stand-in counts after the start and after a relocation"
---

# PERF.127 — A Loading models step at start fills a never-released models cache with every placed model
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md). The user also: "We should be capable of checking out free memory, create a cache, preload, construct
models. [...] May be we should just say that we REQUIRE like 4Gb to 8gb for models cache and 4gb to 8Gb for constructed
rooms cache."
Outcome: a "Loading models · N / M" step of the start monitor (ADR 0242's one line) loads every placed model of the
release (the release's asset list) into the models cache, beside the shader warm-up, and never releases it. The cache's
size comes from ADR 0404 (4-8 GB from free memory at start, `MemoryBudget` the owner). Play opens only when the start
room has no stand-in.
Depends on: FIX.1196 (built together).
Constraints: ADR 0404, ADR 0242 (one start line; the warm-up gate stays), ADR 0244 item 2 (low water), PERF.118 (read-ahead
only for files outside the cache).

Fact and owner: memory.room_budget (`src/runtime/world/memory_budget.gd:plan`) gains the models cache's size beside the
rooms'; new: a fact row for the models cache's membership (owner KitLoad).

## Acceptance

- The start line shows "Loading models · N / M" while the step runs, M = the placed models of the release's asset list.
- After the step and after any relocation, the start and arrival rooms show 0 kit, wall and model stand-ins (walls probe).
- Play opens only when the start room has no stand-in.
- KitLoad's `released` count never names a model in the models cache; models outside it keep today's behaviour.
- The start line names the models cache's and the rooms cache's sizes, and says when the machine is under the
  requirement (ADR 0404 item 3).
- Unchanged: a warm start no more than 2 s longer than today on the test machine.

## Validation

- Fast: a smoke on KitLoad's pin (a pinned file is never released; the count of pinned files equals the list read) and
  on MemoryBudget's two sizes (clamps 4-8 GB, the under-requirement case).
- Deep: the walls probe cold and warm on the test machine, before and after; stand-in counts after relocation.

## Decisions and evidence

- Study sections 1-5: every placed model costs 1.36 GB together, every model 2.29 GB.
- Decided by the user 2026-12-16 (accepted proposal): "every placed model", "never releases it", "zero stand-ins".

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: ticket only (records/loading-1216)
Implemented: nothing yet
Validation: none
Next action: build with FIX.1196 on fix/loading-preload-1216
Blockers / unverified: none
