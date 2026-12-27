---
id: "FIX.1356"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedit orphans"
verification: {"scenario": "The palisade ways out at 12855 south and 12862 north have a gate, a wooden leaf and one palisade; the made-up case passes"}
topic_plan: "self"
fast_check: "unit rule test"
deep_check: "bake and picture"
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedit workers session"]
stage: "in-progress"
branch: "claude/mapedit-defects-1227"
worktree: "mapedit-orphans-1227-abd506"
assignment: {"session": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "name": "Mapedit orphans", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-orphans-1227-abd506", "branch": "claude/mapedit-defects-1227", "started": "2026-12-27T02:03:18Z"}
---

# FIX.1356 — Palisade ways out: every one stands as the culture's palisade gate with a wooden leaf
## Goal and scope

Request, the user's words:

- MAPEDIT.552, 2026-11-09, 13228 Entrance to a Village:
  > the is no exit to the north
- MAPEDIT.552, 2026-11-14, at 13228:
  > There is an exit, but the palisade is doubled
- MAPEDIT.552, 2026-11-16, at 13228:
  > If this is a fence, shall we just use fence gate here? We have proper gate for palisade, right?

Outcome:

The design of 2026-11-16 in MAPEDIT.552, four steps: the ring stands the culture's gate at each way out; that way is the palisade's gate with its own leaf; no hand entry per place; a census.

Area: settlements. Priority: the user asked for one systematic solution.
On the House kit list of 2026-12-21.

### Symptom

13228 north and 12998 south have the timber leaf and one palisade now. 12855 south and 12862 north still have leaf `none`, with the reason "the city draws its own gate", and `palisade` 0.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `palisade_gate()` in `bake/room_rules/side_records/boundary.py` needs a palisade ring, or terrain CITY on the built room together with palisade words.
- Read: `bake/side_pieces/city_ring.py` stands a gate only where the frame's own `rings` row names one.
- Which test fails at 12855 was not run.

## Acceptance

- Made-up case: a palisade ring found from its rooms, with a hidden way out, has a gate and a wooden leaf, and one palisade.
- 12855 south and 12998|13228 show it with Discovery on and off.
- The census lists each way through a palisade with its leaf. None has a stone one.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
camp-gate:12855:side:south
village-gate:13228:side:north
```

## Decisions and evidence

- Map edits: MAPEDIT.552
- FIX.794.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Picture check 2026-12-27

Pictures of a4164a3b9c on the released bake (rented run 1227-011143). 12855 south still shows two fences (acceptance: one). Which test of boundary.palisade_gate fails there has not been run. Next: run it, then a rule on the cause.

## Cause 2026-12-27

Baked data (side_pieces.bin): at 12855 south the ring row is laid (ring:town/12855#1, 2.2 units outside the line, bare gap) and the side also lays its own low fence, which hangs the gate (ced5f99aee, city_ring fenced_inside: no gatehouse where the inner fence hangs it). Same on 5 of 33 ring gate sides: 115477 south, 118851 north, 12855 south, 13964 west, 13966 east. Asked House kit whether the side should lay no fence and the ring's gate carry the leaf. No code changed.

## Note 2026-12-27

Stopped before any code (needs a design decision). Removing the side's fence is not enough: (1) boundary.py decides the fence before the edge table, city_ring.plan() decides the ring after it, so 'the ring carries this gate' is unknown where the fence is laid; (2) a default town ring stands 2.2 units outside the side line, and only course-ring gates have a hung leaf off that line (hung) and a ring cover for hidden ways (cover_wall); wall_kits ring_gates models name no leaf; (3) 12855 south, 13964 west, 13966 east are hidden: a plan() ring stands no gate for them. 118851 north (no map door) lays a fence in data/world for a reason not yet found.
