---
id: "BAKE.147"
kind: "bake"
status: "done"
priority: "P1"
area: "fix"
renamed_from: ["FIX.1348"]
owner: "unassigned"
verification: {}
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# BAKE.147 — A room's hand floor and hand state are lost: three bake readers skip the hand layer
## Goal and scope

Request, the user's words:

- MAPEDIT.1188, 2026-11-25, 5765 Old Farmland:
  > i guess we need terrain type "used to be a wheat field" this one is desolated. a bit of wheat, but mostlz grass

Outcome:

- One resolver of a room's `materials` over the overlay's layer order, used by all three readers.
- The readers' cache keys must take the hand files too.

Area: bake / surface. Priority: a hand's word is dropped without a trace.

### Symptom

- 19 rooms have a `materials.floor` in `layout_hand.json` that `room_floors.json` does not hold. Seven of them are right by rule (the cave shell's own rooms and natural ground).
- 5622 and 5704 say `broken` and `rock` is laid. 109563, 12855 and 5619 have a hand floor and nothing is laid.
- 5765 has cover crop_grain, fallow, variant 0, weeds "patches". Its neighbour 5766, read as abandoned, has the wild variant with weeds "whole".

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- The rooms: proven in the baked data.
- Read: `bake/rooms/room_floors.py:40-43` and `:96-113` take `readings_materials.json`, then `readings.json`, never `layout_hand.json`.
- Read: `bake/surface/road_surfaces.py:43,314` and `bake/surface/desolation.py` (`input_files()`, `_record()`) take `readings_materials.json` only.

## Acceptance

- Made-up case: a hand floor and a hand state set in each layer reach all three readers.
- `room_floors.json` has `broken` at 5622 and 5704.
- 5765 has the wild variant with weeds "whole". The base stays crop grain, so whether it now reads as "mostlz grass" needs its own picture.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
mapedit1188:5765:orbit:0:0.6:26
hand-floor:5622:eyes:0
```

## Decisions and evidence

- Map edits: MAPEDIT.1188
- FIX.1296 and FIX.1299 (hand receipts for the same fields), FIX.1084, FIX.995 (cache keys).

### Finished edits that wait for this

The row for 5765 is already in `<storage>/mapedit-batch/1221/wave2/castle-temple/rows.py`. It has no effect until this fix.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Note 2026-12-25

The code half is done under FIX.1569: 4757ba121b (2026-12-24, on main) gives the three readers one resolver, bake/inputs/room_materials.py, over all overlay layers.
data/world/room_floors.json has `broken` at 5622 and 5704, `earth` at 109563 and 12855. Left to check: 5619 has no floor there, and 5765 needs its state and picture.

## Audit 2026-12-30

Done by 4757ba121b (FIX.1569): all overlay layers are resolved in bake/inputs/room_materials.py. Room 13419 is a separate suspicion, not checked by picture. <storage>/bake-improve-1230/audit/C.md

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
