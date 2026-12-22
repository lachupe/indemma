---
id: "MAPEDIT.1200"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0a610b638fb4ec6360011624adbab0c7"
requested_at: "2026-11-25T22:50:59Z"
closed: "2026-12-12"
---

# MAPEDIT.1200 — this room literally states - cave. But exacly this room has alsop stone walls? I am not sure how to 

## Request and captured context

```json
{
  "context": {
    "current_room": "116341",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116341"
  },
  "created_at": "2026-11-25T22:50:59Z",
  "description": "this room literally states - cave. But exacly this room has alsop stone walls? I am not sure how to handle this",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "0a610b638fb4ec6360011624adbab0c7",
  "rooms": [
    {
      "authored": {
        "centre": [
          341,
          -67
        ],
        "frame": "space:a-secret-cave",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-secret-cave",
        "position": [
          341,
          -67,
          0
        ]
      },
      "key": "mume:11707803",
      "map_id": "116341",
      "mmapper_cell": [
        341,
        -67,
        0
      ],
      "name": "A Secret Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:51:05.007Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 116341 "A Secret Cave" (the Trollshaws, CAVERN): "The walls are completely made up of stones, indicating that the hall might have served some greater purpose than a hideout".
- data/overlays/readings_materials.json: walls hewn_rock (stated, "completely made up of stones"), floor flagstones (stated), culture mannish, family worked. That is the rule working as designed: the words win over the name.
- Reply: keep it; a cave whose walls are masonry. Not checked in a picture by me.
