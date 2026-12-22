---
id: "MAPEDIT.46"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.46"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.46 — Land bake at the Lhun mouth: 104357 an island, sea west of 104361/104362

For the land-bake owner (the other machine's agent). Split out of MAPEDIT.2 (closed 2026-10-16): the room side of the
river mouth is done; what is left is in the bake (data/world/bake.json and the rebake), which only that agent changes.

The user, 2026-10-16: "I also filed a request to open up the rooms like this 104364 and some to the north ... can you
fix this and also fix the sea to match with this opening?", then: "So, this is about room 104364, 104363, 104361 - the
need the same gulf treatement, to get rid of the rocky edge to the west. The island is 104357, it needs to actually
become an island". Screenshot: /home/db/mume/storage/captures/lhun-mouth-104364-20261016.webp.

## Triage 2026-10-29

Carries MAPEDIT.59's look (superseded into this record): 104357 an island, the sea west of 104361-104364 without the rocky edge. Looked at on the one Gulf of Lhun look with FIX.298 (its fix voids the 2026-10-15 pictures). Triage 2026-10-29 (critic-tickets QH-15a, D2-16).

## Goal and scope

1. Carve the cell 61,-56 to water. It holds no room, and the world there is land today (classes.bin water 0, height
   -0.6). It sits between the north bank (878 A Dwarven Home, 877 Outside a Dwarven Home) and the north-west corner of An
   Island in the River 104357, and its land is what joins the island to the bank. The room descriptions agree that water
   belongs there: 104357 "Northwest of this island the river flows over an impassible mud bank"; 104356 "To your west, a
   portion of the current flows over an impassible, shallow mud flat".
2. Turn the cells 60,-59 and 60,-60 into the sea. They are land today (heights -0.6 and -1.4, drawn as sand), west of
   River Lhun 104361 and 104362, whose west sides already open on the sea (MAPEDIT.2, FEAT.54). West of 104363 and
   104364 the world is already water.
3. After the rebake, rerun `python3 tools/sea_mask.py` (FEAT.54: the sea apart from the lakes, derived from
   classes.bin). tests/sea_colour_smoke.gd fails while the mask is stale.
4. Room side, after 1 (any worker): open 104356's west side and 104359's north side onto the carved water. The sea
   hand list (data/overlays/sea_sides_hand.json) would make those two river rooms rooms of the sea, which would show as
   lighter blue patches in the river. Use an inland open-water side kind instead, or ask the user.

## Acceptance

- 104357 has water on every side and at every corner, with no land joining it to the north bank.
- West of 104361 and 104362 the world is sea, meeting the rooms' open west sides; there's no sand strip.
- sea_colour_smoke passes, with the mask rerun.

## Validation

The bake's own checks; tests/sea_colour_smoke.gd; tools/quick_gate.sh. The look is for the user.

## Decisions and evidence

Found 2026-10-16 (gulf-sea-waves). The world's classes.bin and height.bin were read around the cells, and the layout
neighbours of 104357 were checked: all four sides are water rooms, while the cell to its north-west is empty world land.

## Handoff / resume

Updated: 2026-10-16
Commit: none yet
Implemented: none
Validation: none
Next action: the land-bake owner carves the three cells and rebakes.
Blockers / unverified: the bake belongs to the other machine.
Proposed TODO / changelog text: MAPEDIT.46: An Island in the River is an island, and the sea meets the Lhun mouth's
opened west bank.

## Handoff

2026-10-16, the user to the coordinator: "pick up this when baking". Taken by the desktop coordinator into its next
world bake (MAPEDIT.45 round 5, the Misty block); the other machine need not do it.

### 2026-10-18 mapedit8
Room side done (the coordinator's decision): 104356 west and 104359 north open onto the carved water as inland open water, a new side
kind `open_water` (OverlaySchema.SIDE_KINDS; MapPresentation: the side open, no hedge or rock, no bank in water_edges(), never the sea:
SeaLevel reads only sea_edge). Hand lines in spaces.json via tools/place_by_hand/mapedit46_lhun_mouth.json; both rooms taken out of
data/overlays/sea_sides_hand.json (open_sea) and their sea_edge lines out of readings_sides.json. The three coast.carve cells: taken by
the mapedit8 release bake (see the batch report), sea_mask rerun after it. Undo: drop the spec's two rooms' fields; put the two rooms back
in sea_sides_hand.json.

**2026-10-24 audit:** built as MAPEDIT.59; close together.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
