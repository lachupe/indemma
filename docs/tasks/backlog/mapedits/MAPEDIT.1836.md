---
id: "MAPEDIT.1836"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "the named rooms look as the acceptance says in pictures taken after the bake"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell tests.test_cave_tunnels tests.test_edges_kits tests.test_wall_wear"
deep_check: "the edge rule over the whole map, read-only, old records against new"
implementers: ["4b239d31-938c-5f4c-97ec-74f75b0fed03", "High Worker"]
landed: "2c84a5194b3e 2027-01-01"
landed_work: "8431566d1fc6"
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1836 — Sewers of Tharbad: a roof and walls for the Catacombs, the mould tunnel, the bridge's chasm, one wall lining

## Request

Request: the user, 2026-12-31, on the review of the sewers' walls: "What stands out: / Ow, seems like all f this needs fixing".
Rooms / stable keys: the Catacombs 11641 to 11652; the long, low-roofed tunnel 11618 and 11621; the rope bridge 11691; the smugglers' rooms
11653 to 11657, 11662, 11665, 11666; the corridors 11681 and 11701.
Expected result: the Catacombs are a roofed, walled hall under the city; the mould is seen in its tunnel; the rope bridge crosses a drop;
the wall of a room is lined in one stone.

## Acceptance

- The twelve Catacombs have a stone ceiling and walls on every closed side, and no sky, rain, reeds or bushes; their water and pillars stay.
- The Catacombs and the smugglers' rooms wear the same grey stone as before; nothing there turns to brick.
- 11618 and 11621 show the green-grey mould of their words; the rock tunnel 11606 beside them stays rock.
- 11691 hangs over a chasm, not over a floor.
- A wall whose record names one room is lined on its back as the room behind it is.
- Every way that could be walked before can be walked after; no wall outside the sewers changes.

## Validation

Capture rooms: 11642 (whole room and up), 11618, 11621, 11691, 11653, 11701. After the bake.
Before it: the edge rule run read-only over the whole map, old records against new (75465 before and after, none added or lost).

## Edit and acceptance

Fact and owner: hand rows through `tools/place_by_hand/mapedit-20261231-tharbad-sewers.json`; `data/props/bridges.json` `under`;
`data/props/wall_kits.json` `keeps_to_room`; the lining rule `bake/edges/kit_face.py` `kit_behind()`.
Batch: with MAPEDIT.1837, branch mapedit/sewer-review-1231, for the bake after bake1231b. May also settle the missing doorway walls of FIX.2352
in the Catacombs.

## Note 2027-01-01

2027-01-01: the Catacombs 11641 to 11652 take the cave shell's straight dressed stone (data/cave_shell_pilot.json finish.finished), as the Tube of the same work, instead of the stated grey wall kit, which would be refused outside the list of old places; 11646 south is an open mouth. In integration/shared-bake-0101 (947751aaf6, 1a7e4c7fd0). After the bake look at the stone, the water, the pillars and the mouth.

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
