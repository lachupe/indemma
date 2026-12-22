---
id: "MAPEDIT.1027"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f8428539ccb889ad66e21287a7b2d86a"
requested_at: "2026-11-18T23:53:44Z"
closed: "2026-11-20"
---

# MAPEDIT.1027 — make this an instance. THis, 1w, 2w, 1w 1d

## Request and captured context

```json
{
  "context": {
    "current_room": "10341",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "10341"
  },
  "created_at": "2026-11-18T23:53:44Z",
  "description": "make this an instance. THis, 1w, 2w, 1w 1d",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f8428539ccb889ad66e21287a7b2d86a",
  "rooms": [
    {
      "authored": {
        "centre": [
          491,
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
          491,
          -39,
          2.16202449798584
        ]
      },
      "key": "mume:9225450",
      "map_id": "10341",
      "mmapper_cell": [
        491,
        -39,
        0
      ],
      "name": "Backyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:53:49.944Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: Backyard 10341 and Lead-in to a House 10343 stay in the world; the house (Inside a House 109439, Hiding Room 10344) an instance drawn as a house on the border between them (498.5,-39; the rules draw the two side by side at 498 and 499). Undo: drop the line. Visual acceptance: pending.
