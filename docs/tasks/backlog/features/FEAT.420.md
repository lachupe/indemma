---
id: "FEAT.420"
kind: "feature"
status: "open"
priority: "P2"
area: "rooms"
renamed_from: []
owner: "Blue Mountains case coordination"
---

# FEAT.420 — Dwarven hall looks by kind: floors, pillars, painted and carved ceilings (Blue Mountains first)
## Goal and scope

The user's choices of 2026-11-30 for the dwarven halls (ADR 0186), from the look studies of the Blue Mountains curator pass
(indemma-knowledge `generations/image-batches/2026-11-30-bm-halls-2-chatgpt.md`, L1-L8; pictures `dwarven/looks/bm-*` in the
library). Three parts, each a rule by the rooms' words and kind, never a room list; the Blue Mountains halls first, every dwarven
place by the same rules:

1. **Floors by hall kind.** CultureFloors.LOOKS gains dwarven variants drawn from tileable pictures (as the elven paving is):
   `grand` in grey and dark red granite squares with a border (L3, L8 panel 1), `common` the crafts and trade streets' grey
   ashlar (as now), `homes` large plain grey slabs (L4, panel 3), `shrine` blue-grey slate laid in a star (panel 5), `market`
   warm sandstone paving (L2, panel 6); the cavern stays natural rock (FIX.537). The word file data/vocab/dwarven_floor_words.json
   names each variant's words; tools/readings_materials.py writes `floor_look` (a bake input: the Coordinator's bake).
2. **Pillars in grand and long halls.** Square dwarven pillars along the walls carrying the ceiling in the grand halls and long
   avenues (the Hall of Rubies 30, Felak Uzbadul 27, the homes street Dum Khazdul 50, Felak Baruk 18; L3, L4, L6, L7), by the
   colonnade rule; none in the cavern or small rooms. A dwarven square pillar model (picture batch 3).
3. **Ceiling looks.** A room's ceiling may be drawn from a tileable picture its words choose: the painted blue sky with clouds
   (Trader's Way 39: "On the ceiling high above can be seen a bright blue sky dotted with puffy white clouds"), the carved
   tracery (Kizdin Crafts 1: "covered with an intricate pattern of stonework. The lines weave in and out"). RoomCeiling.material_for().

Owned paths: src/runtime/rooms/culture_floors.gd, the ground shader's culture floor, data/vocab/dwarven_floor_words.json,
tools/readings_materials.py, src/runtime/rooms/room_ceiling.gd (material), the colonnade rule (terrain_dressing / prop_arrangement),
assets for the pictures.

## Acceptance

- Each dwarven hall kind shows its floor; a room is given its variant by its words, a room of no variant `common`.
- The named long and grand halls stand with pillars along their walls; the cavern and small rooms have none.
- Trader's Way's ceiling is the painted sky, Kizdin Crafts' the tracery; other rooms unchanged.
- No room id in any rule; a census of the variants per dwarven place.

## Validation

Pictures first (the user's rule): a trial bake through the Coordinator, eye-level captures of the named rooms beside the look
studies; then tests (test_culture_floors.py, the colonnade and ceiling smokes) and the gate.

## Decisions and evidence

- ADR 0186 (the user, 2026-11-30): floors "Yes, per hall kind"; columns "Grand and long halls"; ceilings "Both"; Meshy "Tier 1 now".
- Look studies L1-L8 and murals M1-M6: library `dwarven/looks/bm-*`, `dwarven/murals/bm-*`.
- Today: CultureFloors has dwarven `common` and `grand` drawn in the shader; the ceiling's material is its wall kit's stone or plain
  rock (RoomCeiling.material_for()); the colonnade rule exists (terrain_dressing, prop_arrangement).

- Pillars, found 2026-11-30: the colonnade (TerrainDressing.colonnade(), four pillars in a worked hall of three ways or more) runs
  only in cave terrain (CaveRule.applies_to(), map_terrain.gd); the Blue Mountains halls are CITY and INDOORS rooms, so it never
  reaches them. The grand and long halls' pillars come from the props side: the `column` kind's arranged rows along the walls
  (PropArrangement, `arranged` each/most), a dwarven look (the kit's square pillar, or P1 of batch 3), given by the hall-kind rule.

## Handoff / resume

Next: picture batch 3 (tileable floors and ceilings, the square pillar), then code the three parts on feat/bm-mountains-285 or a
branch of its own, then one trial bake.

Blocked by FIX.738 (2026-11-30): the floors landed in s1130i but data/overlays/readings_materials.json was never regenerated, and a
regeneration now drifts in 848 rooms worldwide, not only floor_look. The floors wait for FIX.738. The painted and carved ceilings
are on feat/bm-props2-285 (a smooth vault between stone ribs, ADR 0190).

## Refresh 2026-12-22

The block is over: FIX.738 (readings_materials.json out of step) is done, so the floors no longer wait. Next: check that the floors stand in the current data, then the ceilings.
