---
id: "MAPEDIT.620"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "75c9054d42c86c7eca88cd33b94b1181"
requested_at: "2026-11-13T19:33:21Z"
landed: "65489570f3c4 2026-12-22"
asked_user: "2026-12-24 65489570f3c4 5e4a181b6d7585b3 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.620 — place some sort of entrance with crack type entrance in the NORTH WEST corner of the room. Keep the 

## Request and captured context

```json
{
  "context": {
    "current_room": "116953",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116953"
  },
  "created_at": "2026-11-13T19:33:21Z",
  "description": "place some sort of entrance with crack type entrance in the NORTH WEST corner of the room. Keep the water under the bridge, it is great",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "75c9054d42c86c7eca88cd33b94b1181",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.0,
          -38.0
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
          214.0,
          -38.0,
          0.512913048267365
        ]
      },
      "key": "fp:ed598ea56cab",
      "map_id": "116953",
      "mmapper_cell": [
        214,
        -38,
        0
      ],
      "name": "Fast Flowing River"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

A crack into the castle's Flooded Basement 116952 stands in the north-west corner of Fast Flowing River 116953 (213.75,-37.75; 0.375 a side), opening east to the river, its look a fissure (hand site in data/overlays/instances_hand.json); the river and the water under the bridge are as they were. Undo: drop the portal map:116953 west of space:dark-entryway from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again; drop the row space:dark-entryway from data/overlays/instances_hand.json. Visual acceptance: pending.

Found refresh 2026-11-14 (landing m1114b2): with this batch's layer the rules split the basement and the four rooms beneath the ruins off the keep as a new cave space:the-road-to-fornost (flagged "opens into a building"); the split follows unrelated hand changes too (the Old Druid's House's display alone gives it), so it is the rules' merge of a place found in two pieces, not this edit. The spec rejects space:the-road-to-fornost by hand and adds the five rooms to space:dark-entryway, so the keep keeps its 15 rooms plus Gates of a Ruined Castle; the found dry run has 0 flagged entries. Undo: drop the space:the-road-to-fornost entry and the five rooms of the add from the spec, apply it again.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, acc1249.json):

> no entracnce

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> Still no entrance. The entrance should be in THIS room, like in the norther western corner. Very small.

Left 2026-11-19 (pack-1119): needs code: the hand crack (portal map:116953 west of space:dark-entryway at 213.75,-37.75, 0.375) is in the layer and spec; it is not drawn: FIX.531 / FIX.555's class (a mouth a hand placed in the room).

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> OW. north west is not as in a ROOM north west of this one. There, north of thje bridge, it should be a CASTLE. In this listeral room, norther western corner should have a small entrance to the dungeon. Open cave.

Capture rooms: 116953

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261114_fornost_road.json; BUT stage_note: acceptance 2026-11-20: broken, see the reco
- the branch field was: mapedit/pack-1119

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1363 (A hand's open cave mouth stays covered with boulders when the map hides its door), and this ticket waits for it.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
