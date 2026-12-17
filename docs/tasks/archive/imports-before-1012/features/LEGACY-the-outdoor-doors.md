---
id: "LEGACY-the-outdoor-doors"
kind: "feature"
status: "done"
priority: "P2"
area: "Decisions waiting for the user"
legacy_id: "LEGACY-the-outdoor-doors"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6799-6815"
---

# The outdoor doors

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6799–6815

- **The outdoor doors**: decided 2026-10-03, "After all looks": they land together once the rock, fence and ground
  families are done. **Landed 2026-10-07** (branch outdoor-doors, brought up to main; docs/outdoor-doors.md): growth, rock,
  ground and built-in-the-country (a fence and a field gate), in the open country only; a town's door (CITY or INDOORS
  either side) keeps what its name gives it and its wall (FIX.65), and where a room wears a wall kit a built door and a
  nameless way are the kit's doorway (the user, 2026-10-07: stone-built, not a hedge; four ways on adra.xml). **No model is
  missing for the dwarven kits** (corrected 2026-10-08, when the archway was to be generated and was looked at first):
  `dwarven/gate` is itself an open archway carved on both faces, its clear opening 1.44 wide and 2.75 high, and a
  dwarven way stands shut only because the kit hangs its stone leaf in it (`leaf: "stone"`; `gate_open` is read only
  for a kit with no leaf, map_room_view.gd "standing_open"). What is open is a rule, when a dwarven way hangs no
  leaf: the question and its options are above, under "Meshy" (entry 15 of docs/meshy-generation-list.md). Left, from the doc's "Files and landings":
  - item 2: fill `view.door_families` from `door_look()` in room_sides.gd and map_room_view.gd, drop
    `RoomDoors.made_of()`'s reach into `view._catalogue`, and cache `door_look()` per edge on the layout;
  - item 5: hand entries (`door_looks`) and a readings layer, which is Y.6;
  - item 6: the leaves of the open-to-roofed and open-to-underground doors.
  Unverified: never seen in play or animated; the palisade never captured; the boulder's arc carries it about 2 into
  the room, where the character walks through it; a fence runs the whole side, corner to corner, and meets whatever
  stands at the corners.

## Wrap-up 2026-10-25

The user, 2026-10-25: "Are all topics from the cleanup closed? Wrap up, i guess and close". Every item of this bundle was checked against the records and the code on main; each is mapped below to a standalone record (its status in brackets), to work already done, or to an obsolete line. The bundle is closed; the work lives on in the records.

| Item | Result |
| --- | --- |
| Landed 2026-10-07: growth, rock, ground and built-in-the-country doors in the open country | done on main: docs/outdoor-doors.md; the user's stone-built decision of 2026-10-07 applied |
| When a dwarven way hangs no leaf (options a / b / c) | record FEAT.97 (open), FEAT.108 (open), MAPEDIT.104 (needs-decision); option (c) was MAPEDIT.15's proposed fix (done) |
| Item 2: fill `view.door_families` from `door_look()`, drop `RoomDoors.made_of()`'s reach into `view._catalogue`, cache `door_look()` per edge | new record FEAT.114 (the code still carries the `TODO(outdoor doors)` at src/runtime/rooms/room_doors.gd:263) |
| Item 5: hand entries (`door_looks`) and a readings layer | record Y.6 (needs-review) |
| Item 6: the leaves of the open-to-roofed and open-to-underground doors | new record FEAT.114 |
| Unverified: never seen in play or animated; the palisade never captured; the boulder's arc carries it about 2 into the room; a fence meets what stands at the corners | new record FEAT.114 (carried as evidence, to look at when the doors are next walked) |
