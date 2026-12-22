---
id: "MAPEDIT.918"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3bc8be4799738b0dd26853e7cde96d2e"
requested_at: "2026-11-17T14:14:47Z"
closed: "2026-11-27"
---

# MAPEDIT.918 — ok, the sea is for some reason also to the east. This got to be fixed

## Request and captured context

```json
{
  "context": {
    "current_room": "1607",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1607"
  },
  "created_at": "2026-11-17T14:14:47Z",
  "description": "ok, the sea is for some reason also to the east. This got to be fixed",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3bc8be4799738b0dd26853e7cde96d2e",
  "rooms": [
    {
      "authored": {
        "centre": [
          47,
          -86
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          47,
          -86,
          0
        ]
      },
      "key": "mume:10673363",
      "map_id": "1607",
      "mmapper_cell": [
        47,
        -86,
        0
      ],
      "name": "Inside the Grey Havens"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:14:56.880Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Checked 2026-11-25 (branch fix/solo-batch-1; no change of its own)

Met by FIX.545's fix of 2026-11-22 (frame_land HAND_LAND: Harlond's land east of Rampart Road, landed): east of 1607 and its
wall lies land now, no sea. The land there is still plain flat ground with no dressing (FEAT.259/261). Picture (preview bake on
main's land): `<storage>/solo1-shots/r2/1607-play.png`.
