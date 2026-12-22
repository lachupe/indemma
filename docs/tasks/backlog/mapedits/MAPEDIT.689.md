---
id: "MAPEDIT.689"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "449a34b1a57379f05df08bd203f005bb"
requested_at: "2026-11-13T21:26:52Z"
closed: "2026-11-14"
---

# MAPEDIT.689 — make this and room 1n instance

## Request and captured context

```json
{
  "context": {
    "current_room": "99390",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99390"
  },
  "created_at": "2026-11-13T21:26:52Z",
  "description": "make this and room 1n instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "449a34b1a57379f05df08bd203f005bb",
  "rooms": [
    {
      "authored": {
        "centre": [
          280.0,
          -75.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          280.0,
          -75.0,
          0.299347877502441
        ]
      },
      "key": "mume:14255637",
      "map_id": "99390",
      "mmapper_cell": [
        278,
        -71,
        0
      ],
      "name": "A Dark and Muddy Culvert"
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

## Outcome 2026-11-14 (batch 6 of 2026-11-14, branch mapedit/batch6-caves)

A Dark and Muddy Culvert 99390 and the room 1n of it, Thorny Cavern 99388, are one cave instance again
(`space:thorny-cavern`, spec tools/place_by_hand/hand_20261114_thorny_cavern.json): entered north from Thorny Brush 5213,
the culvert's mouth inside 5213 against its north side (0.5 x 0.25), Thorny Brush 99384's hidden way down a side way
with no model; the rooms at their MMapper places in the instance's frame. The stacking one storey under the road
(spec hand-20261107-d, MAPEDIT.503/504) is taken out of the layer and the spec. The see-through look of MAPEDIT.503 was
the instance's drawing, not its place; if it shows again it is a rendering fix, not a map edit.
Undo: drop `space:thorny-cavern` (lines ending "(tools/place_by_hand.py, hand-20261114-thorny-cavern)") and put back
the two position lines of spec hand-20261107-d (git history). Visual acceptance: pending.
