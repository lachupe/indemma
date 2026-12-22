---
id: "MAPEDIT.1028"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c264c1350c1d71446e3ab98ca54342e1"
requested_at: "2026-11-18T23:54:24Z"
closed: "2026-11-20"
---

# MAPEDIT.1028 — nevermind, this room may be placed outside in the world. East is the house-instance

## Request and captured context

```json
{
  "context": {
    "current_room": "10343",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "10343"
  },
  "created_at": "2026-11-18T23:54:24Z",
  "description": "nevermind, this room may be placed outside in the world. East is the house-instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c264c1350c1d71446e3ab98ca54342e1",
  "rooms": [
    {
      "authored": {
        "centre": [
          489,
          -39
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          489,
          -39,
          2.05842399597168
        ]
      },
      "key": "mume:4368344",
      "map_id": "10343",
      "mmapper_cell": [
        489,
        -39,
        0
      ],
      "name": "Lead-in to a House"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:54:29.533Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: Backyard 10341 and Lead-in to a House 10343 stay in the world; the house (Inside a House 109439, Hiding Room 10344) an instance drawn as a house on the border between them (498.5,-39; the rules draw the two side by side at 498 and 499). Undo: drop the line. Visual acceptance: pending.
