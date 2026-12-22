---
id: "MAPEDIT.682"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "63461a04d607ef243125a7668bb8b25e"
requested_at: "2026-11-13T21:22:18Z"
closed: "2026-11-14"
---

# MAPEDIT.682 — in this room the char is standing underwater

## Request and captured context

```json
{
  "context": {
    "current_room": "5002",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5002"
  },
  "created_at": "2026-11-13T21:22:18Z",
  "description": "in this room the char is standing underwater",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "63461a04d607ef243125a7668bb8b25e",
  "rooms": [
    {
      "authored": {
        "centre": [
          260.0,
          -78.0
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
          260.0,
          -78.0,
          0.398260861635208
        ]
      },
      "key": "mume:14127924",
      "map_id": "5002",
      "mmapper_cell": [
        260,
        -78,
        0
      ],
      "name": "Ford over the Nen-i-Sul"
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

## Outcome 2026-11-14 (FIX.497, branch fix/497-waded-shallows)

Fixed as a class at the bake (needs the release bake): a SHALLOW room's bed is never deeper than SHALLOW's channel (0.7 under its water),
whatever channel carved it. This room stood 1.6 under the water at its middle and arrival spots (a canyon's or a river's depth). Map-wide
147 SHALLOW rooms were over wading depth (tools/walk_depth.py); tests/test_walk_depth_ratchet.py holds the count. Visual acceptance: the user's.
