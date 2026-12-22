---
id: "FEAT.317"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FEAT.317 — Dwarven grand floors: a border course along the walls
## Goal and scope

The user, 2026-11-18, of FEAT.313's grand dwarven floor (CultureFloors "grand", terrain_body.gdshaderinc dwarven_grand()): "border along
walls as a follow-up". A continuous border course along the room's walls, one slab wide, a different shade, square corners. The floor
shader does not know a room's walls today: it needs per-side wall data (which sides of the room have a wall) passed as a uniform from the
room view (RoomMaterials.dress_culture_floor() / the side bake), then the border drawn from the room-local edge distance on those sides.
The reference sheet (storage/floors313/REFERENCE.md, section 4, GRAND 4) has the traits. Sources: Tolkien's text, the Jackson films and fan
art/games only; Rings of Power is not a source.

## Acceptance

- Grand dwarven rooms with walls show one border course along each walled side, meeting at square corners; common floors and other peoples' floors unchanged.
- No per-culture branch outside CultureFloors' table.

## Validation

Topic mode (docs/manual/landing.md): one preview bake only if the wall data comes from the bake; captures of 77, 20, 30.

## Decisions and evidence

- Split from FEAT.313 (decided by the user, 2026-11-18).

## Handoff / resume

Updated: 2026-11-19 CET
Done (branch topic/border-317, game code only, no bake): the grand dwarven floor lays a border course (one slab wide, long slabs lengthwise, square corner slabs, a warmer lighter tone, a broad dark parting joint) along each side the room has no exit through. RoomMaterials.closed_sides() reads the room's exits and dress_culture_floor() sets the shader's floor_walls; accepted by the coordinator after round 2 (pictures storage/border317/after2). Rule tests in tests/test_culture_floors.py; quick_gate passed.
Next action: land with the package (no bake needed: land.sh decides).
Blockers / unverified: pillar plinths have no border (props, not known to the floor shader); room 77 has exits on all four sides, so no border by the rule.
