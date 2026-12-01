---
id: "MAPEDIT.1223"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f2e23c31e4e140ddee0127f33685637d"
requested_at: "2026-11-25T23:44:18Z"
---

# MAPEDIT.1223 — this is a barn, not a city. We need better inner kits

## Request and captured context

```json
{
  "context": {
    "current_room": "120206",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120206"
  },
  "created_at": "2026-11-25T23:44:18Z",
  "description": "this is a barn, not a city. We need better inner kits",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "f2e23c31e4e140ddee0127f33685637d",
  "rooms": [
    {
      "authored": {
        "centre": [
          395,
          -80
        ],
        "frame": "space:house-120206",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:house-120206",
        "position": [
          395,
          -80,
          0
        ]
      },
      "key": "mume:15894075",
      "map_id": "120206",
      "mmapper_cell": [
        395,
        -80,
        0
      ],
      "name": "Old Barn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:44:24.202Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/batch3-1130, the Trollshaws and the Ettenmoors rim): asks for better inner kits for a barn (space:house-120206 draws Barn.glb as an instance): the inside kit is code or models. Left open.
