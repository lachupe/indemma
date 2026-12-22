---
id: "MAPEDIT.531"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4eb011a3102621132ae2f90cc71544be"
requested_at: "2026-11-09T22:40:39Z"
closed: "2026-12-12"
---

# MAPEDIT.531 — make this room an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "12340",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12340"
  },
  "created_at": "2026-11-09T22:40:39Z",
  "description": "make this room an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4eb011a3102621132ae2f90cc71544be",
  "rooms": [
    {
      "authored": {
        "centre": [
          285.0,
          -168.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          285.0,
          -168.0,
          0.923065185546875
        ]
      },
      "key": "mume:9486205",
      "map_id": "12340",
      "mmapper_cell": [
        285,
        -168,
        0
      ],
      "name": "Underground Sluice"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B1 2026-11-10, spec `tools/place_by_hand/hand_20261110_eregion_village.json`, branch mapedit/eregion-village-b1): the Underground Sluice 12340 is no longer a lone room in the world: it is a room of the new instance `space:hidden-village` (the whole hidden village, see MAPEDIT.532), a storey under the village, east of the Flooded Underground Chamber 12339 it opens west into. Its way in from Muddy Tributary 12181 (north) is one-way and stays a way into the instance.
Choice (by the user's layout rule, "place the layer one level below, visible and with diagonal connectors"): 12339 and 12340 are underground (MMapper drew them on the village's storey); they stand one storey down, 12339 one cell south of the Fishing Platform 12335 it is up from, so that way is a diagonal connector.
Undo: drop the lines of mume:9486205 and mume:5702096 and space:hidden-village from the spec and apply again (or take them out of data/overlays/layout_hand.json).
Visual acceptance: pending (the user's look after the landing).

Held back (2026-11-10, follow-up session): the Underground Sluice 12340 is a world water room (RAPIDS, 285,-168, storey 0). Taking it into the instance would leave its cell empty. That is the same failure that pulled MAPEDIT.528 and 530 from pkg-1110b (a closed hollow, a side with no pieces). The rest of the hidden village (532) is the instance, space:hidden-village. The sluice joins it once the bake gives ground to the cells an instance vacates; that fix goes to P2.2 after the preview bake.

Note (2026-11-10, P2.2 vacate worker): the vacated-cells rule FIX.442 is on branch fix/vacated-cells (WIP, not landed); the Sluice line waits for it.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: dae1a5422 (batch B1, mapedit/eregion-village-b1); held back by 9c743697a
Implemented: nothing for this room: the Underground Sluice 12340 (mume:9486205) stays a world water room (RAPIDS), out of space:hidden-village.
Validation: none for this room; the village instance itself is MAPEDIT.532.
Next action: when FIX.442 (vacated cells get ground, branch fix/vacated-cells, not landed) is on main, add the sluice's line to the village spec again and preview-bake.
Blockers / unverified: FIX.442; the cell the instance vacates would be empty until then (the failure of MAPEDIT.528 and 530).

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): held: the sluice is a world water room, taking it into the instance leaves its cell empty until FIX.442 (vacated cells) lands. Not staged.

Capture rooms: 12340

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (high): handoff says landed/fixed and names main commit dae1a5422; hand spec on main: hand_20261110_eregion_village.jso

## Picture check 2026-12-11

Room 12340, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b2/MAPEDIT.531/12340-play-north.png (one orbit view, laptop).

Verdict: pass. Walled sluice room stands isolated in empty space with exit icons: reads as an instance (dark but clear).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: pass (Walled sluice room stands isolated in empty space with exit icons: reads as an instance (dark but clear).)
