---
id: "FIX.928"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Blue Mountains (worker)"
stage: "gate"
branch: "fix/door-faces-928"
---

# FIX.928 — A door needs both faces (or a one-way's one face): a door flagged on one face of a two-way passage is no door (6919 west; 56 sides)
Area: edges (`src/shared/rooms/edge_ways.gd` door ~:974, `src/shared/map/map_presentation.gd` ~:1536: a door where either face flags one)
Depends on: none
Owner: Blue Mountains (worker)
Branch / worktree: fix/door-faces-928 (stacked on fix/exit-predicate-925)

## Goal and scope

The user's decision, 2026-12-05, verbatim (asked "How should a one-sided door flag be treated?"): "This does not exits, unless a oneway, really. That place i reported - there is no door, for sure. Either the map is wrong or our reading procedure places a door where there is none."
Their report (MAPEDIT.1362, Sinister-looking Cave 6919): "West for sure has no door. None at all. The western room confirms it."

Today a side is a door when EITHER face flags DOOR (the rule above). In MUME a door belongs to both sides; a door flag on one face of a two-way passage is a map inconsistency, not a door. 56 such sides in the map (21 hidden), all baked as doors (storage `exits-audit/FINDINGS.md` F8, `FABLE-REVIEW.md`).
Rule: a two-way side is a door only where BOTH faces flag DOOR; a one-way exit (no exit back) takes its door from its one face. One rule in one place (with FIX.925's exit predicate), the either-face path deleted, a contract test.

Known consequence (to look at, not a reason to keep the old rule): 30 of the 56 are the Thorny Brush belt along the Old East Road, flagged DOOR + DELAYED + DAMAGE on the brush face only; they stop being doors and keep their other flags. Whether the brush should be drawn as such is its own look question.

## Acceptance

- No two-way side is a door unless both faces flag DOOR; a one-way's door from its face (contract test over the map: 0 one-face doors on two-way sides).
- 6919:west|116313:east is no door.

## Validation

The contract test; tools/quick_gate.sh; an edge bake compared with today's (the 56 sides change, nothing else).

## Decisions and evidence

- 2026-12-05, the user, on the Thorny Brush: "exits back are "oneways" in you enter and there is a door back, closed and hard to open. Bushes only let you in, but not out. Your reading is correct". The brush's north faces are doors the map records on one face; under this rule they are one-way doors from that face (the road's south exits are the one-ways in).

- 2026-12-05, the user (above): one-face doors on two-way passages are no doors. Against Fable's review's D1 (keep them), which the user's word replaces.
- 2026-12-05, the user, on a one-way's door (one face only, no exit back): "If there is such a situation, we can probably move the door a bit more into the room, where the door is present. But hnestly there is no godo way". An option for the look of a one-way door (set inside the room that has it, not on the shared side), not a requirement; decide with a picture.
- 2026-12-05, the user, on a one-way door they remember (verbatim): "I mean, i remember there is a case west of neni bridge, if you go like some west then south into a weird zone, there will be a room with a door to the north, i think bushes. And this exit leads as one way right 1n of the door. When you go north, there is no exit back south" and "Neni i sul bridge all west south i think 2west all south and then on the map some west some north." That is 4602 In Front of a Big Cliff (the one-way cliff zone south of the Old East Road, 17 cells west of the Bridge over the Nen-i-Sul 5012): north HIDDEN DOOR -> 3431 Old East Road, no exit back. The map has it right and the bake draws it as a door with a thicket leaf on both faces: a true one-way door, which keeps its door under this rule.
- Open, separate: the Thorny Brush belt west of the Last Bridge (5174, 5203, 5206, 5207, 5210, 5211, 97466 ...): north DOOR + DELAYED + DAMAGE onto the Old East Road, and the road rooms have a plain south exit back. Under this rule they are no doors unless the road's south exits are wrong rows (then corrections, FIX.927, and the brush doors become one-way doors). To check in the game.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: after FIX.925 (one exit predicate), the door rule beside it; starts after Cities' doorfit lands (same edge files)
Blockers / unverified: none

### Slice 1 (2026-12-05, Blue Mountains (worker), fix/door-faces-928)

Implemented: the rule beside ExitRule.is_exit(): `ExitRule.side_door()` (two faces), `door_face(rooms, id, direction)` (the one
answer: a two-way side's face is a door only where its way back flags DOOR too; a one-way's, or a door to no room of the map, from its
own face) and `finish_doors(rooms)`, which MapCatalogue.load_xml() runs once over the read map: a DOOR that is no door is taken off its
face (DOOR, door flags and name; kept under `map_door`). Mirror bake/exit_rule.py (side_door, door_face, door_faces, finish_doors);
mapxml.read_map() returns the same rows, mapxml.hidden_ways(), closed_sides' exit rows and tools/doors_census.py ask it. Parity rows
added to tests/fixtures/parity/exit_rule.{xml,json} (rooms 5, 6: 6919's case, a lid on both faces, one-way doors; `door` on every row).
The either-face paths (edge_ways.gd _door()'s face-b fallback, map_presentation.gd door_entry()'s look across) now fire only for a
one-way door, since the reading took the one-face DOOR off; ~70 single-face DOOR readers (secret_door(), Discovery, minimap, sync_map)
read the rule the same way. Facts row `door.faces` (forbids a raw MapExit's `"DOOR" in x.flags`), drawn check
tests/test_exit_rule.py MapDoors.
Measured: 56 faces lose their door (21 HIDDEN), exactly the audit's F8 sides, nothing else; 32 of them the Thorny Brush belt (30 Thorny
Brush + 2 Dark Clump of Trees 114476), listed for FIX.927 in storage houses-sides-1202/exits/FIX928.md.
Validation: python tests.test_exit_rule (map contract: 0 one-face doors on two-way sides, 6919 west no door) and the related suites;
Godot exit_rule_smoke, doors_smoke, offline_doors_smoke, edge_kinds_smoke, discovery_smoke. The drawn check skips (NEEDS BAKE: 50
one-face door edges in today's edges.json.gz) until an edge bake.
Unverified: the edge bake (not run); the look of the 56 sides. FIX.926 will change door_face()'s way back (today: any target whose
opposite exit leads here). The door flags (DELAYED, HIDDEN) leave with the door; DAMAGE stays.

