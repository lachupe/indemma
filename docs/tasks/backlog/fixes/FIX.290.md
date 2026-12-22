---
id: "FIX.290"
kind: "fix"
status: "done"
priority: "P2"
area: "ways"
legacy_id: "FIX.290"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.290 — No bare wedge for a way up or down: steps on roads and in built places, the kit's ramp in the open

## Goal and scope

The user, 2026-10-25, with a screenshot at 3991 Road inside the Walls (Fornost, ROAD; its way up to 3996 marked ROAD): "Why are
we using this brick, if we have better stairs?" The way up stood as a bare brown wedge on the grass.

Cause: a way drawn as a slope (RoomWays.way_of()) was cut as steps only in stone (RoomWays.worked(): a city or a building at
either end, or words of steps), took the way kit's scree slope only where the room's words named loose rock (its tags), and
otherwise fell to Mesher.slope(): the plain wedge. 727 of the map's 994 slopes were that wedge.

Fixed as a class (branch fix/no-bare-wedge):
- RoomWays.worked() also takes a road (a ROAD room at either end, or the exit marked ROAD) and a ruin (WORKED_WORDS: ruin,
  ruins, ruined): such a slope is stone and RoomWaysBuilder.hewn() cuts it as steps.
- A slope cut as steps takes the stair models (RoomWaysBuilder.model_kind(): the way kit's stone flights, chosen_model() by fit,
  words and the room's hash), else the built flight in WayMaterial's stone.
- A natural slope (rock or earth) takes the way kit's ramp (model_material(): the scree slope, textured, seated in the land),
  whatever the words (pick_model() falls back to every ramp for a slope): the bare wedge stays only where the kit is not
  installed (Mesher `bare` counts it).

## Acceptance

- No way up or down draws Mesher.slope()'s bare wedge where the way kit is installed (tools/wedge_census.gd: after, 0 bare).
- A slope on a road, along an exit marked ROAD, in a city, a building or a ruin is steps; one over fields, hills, forest, earth
  or rock is the kit's ramp (tests/stairs_smoke.gd: the made-up road, ROAD-flagged and field slopes; model_kind(),
  model_material(); a ramp chosen where no words name loose rock).

## Validation

- Census (tools/wedge_census.gd, map adra-2026-09-20): slopes before {steps 175, ramp 92, bare 727}, after {steps 253, ramp 741,
  bare 0}; 732 ways change: bare -> ramp 654, bare -> steps 73, ramp -> steps 5 (ruin words). By terrain: FIELD 159, TUNNEL 109,
  HILLS 95, CAVERN 90, MOUNTAINS 83, FOREST 68 to the ramp; ROAD 28, FIELD 19 (ROAD-flagged exits), HILLS 12 to steps. The list:
  storage/tmp/no-bare-wedge/census.json.
- Captures (off screen, Forward+, current main against the branch, the shipped world): 3991 (the user's view: the wedge is now a
  stone flight), 542 Grassy Slope and 606 On the Shore of a Lake: storage/tmp/no-bare-wedge/{before,after}/png.
- stairs_smoke, architecture_smoke pass.

## Handoff / resume

Not landed. The stair models' steepness filter (pick_model()) leaves most road slopes the built flight (textured stone, FIX.272);
a lower-rise stone flight model would let more of them stand as the kit's flights.

## Accepted

The user, 2026-10-25, on the review page: "No bare wedge (3991 and everywhere) Accepted".
