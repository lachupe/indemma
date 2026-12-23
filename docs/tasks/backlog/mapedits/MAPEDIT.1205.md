---
id: "MAPEDIT.1205"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cd25d733d2d874d28ad924f6bc531b54"
requested_at: "2026-11-25T23:00:54Z"
---

# MAPEDIT.1205 — this cave ... there is for sure room for normal hill with proper entrance to the south?

## Request and captured context

```json
{
  "context": {
    "current_room": "6179",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6179"
  },
  "created_at": "2026-11-25T23:00:54Z",
  "description": "this cave ... there is for sure room for normal hill with proper entrance to the south?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "cd25d733d2d874d28ad924f6bc531b54",
  "rooms": [
    {
      "authored": {
        "centre": [
          352,
          -82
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
          352,
          -82,
          1.57566237449646
        ]
      },
      "key": "mume:7662748",
      "map_id": "6179",
      "mmapper_cell": [
        352,
        -82,
        0
      ],
      "name": "A Vertical Escarpment"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:00:59.982Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 6179 south: hidden portal, land laid and raised, way_cave_mouth_narrow x1.5, seats [2.3,0] Owed: a picture after the next bake (MAPEDIT_1205:6179:eyes:180).
