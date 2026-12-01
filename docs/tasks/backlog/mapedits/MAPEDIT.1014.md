---
id: "MAPEDIT.1014"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5e95aee2e074d056a22e9e47fcefe1ff"
requested_at: "2026-11-18T23:37:02Z"
stage: "shots"
branch: "mapedit/pack-1119"
stage_note: "likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit_1119_valley_edge_perch.json; BUT stage_note: acceptance 2026-11-20: broken, see the"
---

# MAPEDIT.1014 — This peak has to be moved a bit to the east, somehow. make it take a quarter of the room? Or at leas

## Request and captured context

```json
{
  "context": {
    "current_room": "22650",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "22650"
  },
  "created_at": "2026-11-18T23:37:02Z",
  "description": "This peak has to be moved a bit to the east, somehow. make it take a quarter of the room? Or at least squaaze it not south noth wise, but east west instead and place it to the east. There is a catch though, that the western part will have an up/down connection with the room to the east of this peak (its way down below) and the ledge has to work somehow",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5e95aee2e074d056a22e9e47fcefe1ff",
  "rooms": [
    {
      "authored": {
        "centre": [
          478,
          -66
        ],
        "frame": "space:the-valley-edge",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          478,
          -67,
          4.35801649093628
        ]
      },
      "key": "mume:6833891",
      "map_id": "22650",
      "mmapper_cell": [
        478,
        -66,
        1
      ],
      "name": "On Top of the Huge Rock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:37:07.512Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): specs tools/place_by_hand/mapedit_1119_valley_edge_perch.json (the rules' perch space:the-valley-edge turned down; apply first) and mapedit_1119_valley_edge_rock.json: On Top of the Huge Rock 22650 a world room a storey over the north-east quarter of The Valley Edge 9108's cell (478.25,-66.75, 0.5 x 0.5), the user's "take a quarter of the room ... place it to the east". 9108 keeps its whole cell, so its way up meets the rock's west side ("sheer except the western edge where descent seems possible") and its climb down east to Fertile Cove 9088 keeps the south half of the east side beside the rock: the user's catch. Trial batch (../storage/mapedit-batch/c3-pack1119): 22650 at (478.25,-66.75) storey 1, 0.5 x 0.5; 9108 whole cell (was half a cell in the perch); the spec's exits that do not meet 8 -> 4 (the four left are the edge's climbs down east, 9107/9108/8877 to the valley, as before); arrows 211 -> 211. Undo: drop both specs' lines (the space and the room line) and apply. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> I actually hoped it would stay a room in the space here. May space be found for the actual rock? If not, let it take the eastern part of the 9108 and try to place the down exit somehow

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Not done here (fix/ground-bumps): the 11-20 acceptance asks for the Huge Rock 22650 as a room in its space (or the eastern part of 9108 with the down way placed): a miniature placement, not a ground bump; for the map-edit/miniature worker.

Capture rooms: 22650, 1014
