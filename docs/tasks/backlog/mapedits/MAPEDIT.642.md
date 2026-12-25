---
id: "MAPEDIT.642"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f2db2fdca4cd8f281f01f3f3d0e6ec5a"
requested_at: "2026-11-13T20:24:34Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.642 — this room is actually a cavern. Description suggest it might be placed for example 1 east or 1 north

## Request and captured context

```json
{
  "context": {
    "current_room": "117954",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117954"
  },
  "created_at": "2026-11-13T20:24:34Z",
  "description": "this room is actually a cavern. Description suggest it might be placed for example 1 east or 1 north of the parent room and presented as an exit down.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f2db2fdca4cd8f281f01f3f3d0e6ec5a",
  "rooms": [
    {
      "authored": {
        "centre": [
          237.0,
          -51.0
        ],
        "frame": "space:wide-cavern",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:wide-cavern",
        "position": [
          237.0,
          -51.0,
          0.0
        ]
      },
      "key": "mume:7183777",
      "map_id": "117954",
      "mmapper_cell": [
        237,
        -51,
        0
      ],
      "name": "Wide Cavern"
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

The Wide Cavern 117954 is a cave instance entered by the way down from Cedar Brake 117952, its mouth in the free cell east of the brake (231,-61; half a cell a side, facing the brake), where the grid has the cavern, instead of a stair miniature under the brake. Undo: drop the space entry space:wide-cavern from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> North is still fully accessable. Get fable adviser to study the situation with the exits.

## Worker me1115b 2026-11-15 (branch mapedit/me1115b)

Not mine: the user's complaint is that the exit north is still fully accessible (open side/door, waits for the door worker and m1115j). Left in fixing.

Capture rooms: 117954

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261114_fornost_road.json

## Status 2026-12-23

Checked in the baked data of today: it looks met. 117952:north 18 thicket + 3 tree pieces, no north exit; 117954:north closed by shell wall; cavern is an instance east of the brake. The adviser study was never done. Guard: none Owed: a picture after the next bake (look: cedar:117952:orbit:0:0.7:20).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
