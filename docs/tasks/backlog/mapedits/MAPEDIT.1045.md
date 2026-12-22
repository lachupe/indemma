---
id: "MAPEDIT.1045"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9e447bde09a2e46bf0edb4f5e030a6d2"
requested_at: "2026-11-19T00:10:08Z"
closed: "2026-11-20"
---

# MAPEDIT.1045 — instance, this and southern rooms, place between rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "108738",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108738"
  },
  "created_at": "2026-11-19T00:10:08Z",
  "description": "instance, this and southern rooms, place between rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9e447bde09a2e46bf0edb4f5e030a6d2",
  "rooms": [
    {
      "authored": {
        "centre": [
          513,
          -87
        ],
        "frame": "space:hidden-path-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          511,
          -80,
          2.09841299057007
        ]
      },
      "key": "mume:8701456",
      "map_id": "108738",
      "mmapper_cell": [
        513,
        -87,
        0
      ],
      "name": "Inside the Vegetation"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:10:14.157Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The hidden path (Inside the Vegetation 108738, Hidden Path 104784; space:hidden-path-2, the rule's miniature) is now an instance between its two hidden doors: north from Copse of Dried Bushes 104781 and south from Tangled Bushes 104782, which are neighbours. One cave-mouth icon stands on the side between them (511,-79.5). Spec hand_20261119_mirkwood_west.json. Undo: drop the hidden-path-2 line. Visual acceptance: pending.
