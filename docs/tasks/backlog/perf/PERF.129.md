---
id: "PERF.129"
kind: "perf"
status: "superseded"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "An evicted room reloads from the disk level without a rebuild; a stale stored room is rebuilt"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "A smoke evicts a room, asks for it again and counts builds and reads, and one with a changed stamp"
deep_check: "A Bree walk out and back under a small RAM level, build counts before and after"
superseded_by: "FEAT.664"
closed: "2026-12-21"
---

# PERF.129 — A disk cache of constructed rooms in the user folder: an evicted or swapped-out room reloads, not rebuilds
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md). The user: "this last bit with construct, prepare and keep models ready should work well even if memory gets
swapped out" and "4gb to 8Gb for constructed rooms cache".
Outcome: the constructed-rooms cache (FrameCache) gains a disk level in the user folder: a room the RAM level evicts is
written there, and a room asked for again is read back instead of being rebuilt. The RAM level's size is ADR 0404's.
Depends on: PERF.127 (the sizes). Coordinate with PERF.36 (room tiles), whose tiles may already be the stored form.
Constraints: ADR 0404 item 5; ADR 0244 item 2 (low water still evicts); a room's stored copy is invalid when the
release, the map or a live edit changes it.

Fact and owner: memory.room_budget; new: the disk level's validity (owner FrameCache).

## Acceptance

- A room evicted from RAM and asked for again is read from the disk level: the room build counter does not rise.
- A stale stored room (other release, other map stamp, live edit) is never drawn; it is rebuilt and rewritten.
- The disk level stays within a size the ticket records, and its folder is in the user folder, never the install.

## Validation

- Fast: a smoke that evicts a room, asks for it again and counts builds and reads; one with a changed stamp.
- Deep: a Bree walk out and back under a small RAM level, build counts before and after.

## Decisions and evidence

- Proposal accepted by the user 2026-12-16; disk size and format to settle in refinement with PERF.36's owner.
- Runtime-built study 2026-12-17 (indemma-knowledge `studies/loading-1216/runtime-built.md`; the user: "I want everything to be loaded before we actually let player in"): what a region holds in the cache is 60-100 nodes and 0.15-0.3 MB of meshes a room; the whole world is about 5-7 GB and two million nodes (22,838 rooms), so the disk level is the only way to keep it and the ADR 0404 size (4-8 GB) matches. Forest tour: 219 rooms, 9,278 code-built nodes / 1,533 unique meshes / 31 MB plus 6,242 derived nodes / 59.5 MB; Bree 174 rooms; a relocation builds 20-60 rooms (arrival fill 9.6-18.1 s after Play today). The disk level reads rooms the ring needs at the PERF.141 hold, fed by PERF.36's tiles; the per-room share that stays live (doors' state, exit markers, discovery) is not stored.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: ticket only (records/loading-1216)
Implemented: nothing yet
Validation: none
Next action: refine with PERF.36's owner
Blockers / unverified: none

## Superseded 2026-12-21 by FEAT.664

ADR 0428 keeps prepared rooms in RAM and voids the disk cache with eviction. Audit 2026-12-21, reviewed by Fable.
