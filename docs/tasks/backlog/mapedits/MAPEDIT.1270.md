---
id: "MAPEDIT.1270"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c0fac3ddcbd1cdc6cafdbde47de8a0bc"
requested_at: "2026-11-28T00:40:03Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1270 — it seems this whole block needs to be in the same instance as roor 1n, and i mean it including the i

## Request and captured context

```json
{
  "context": {
    "current_room": "119310",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119310"
  },
  "created_at": "2026-11-28T00:40:03Z",
  "description": "it seems this whole block needs to be in the same instance as roor 1n, and i mean it including the instance behind that entrasnce S W S E S E E E",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "c0fac3ddcbd1cdc6cafdbde47de8a0bc",
  "rooms": [
    {
      "authored": {
        "centre": [
          375,
          -138
        ],
        "frame": "space:a-space-in-the-ancient-broken-road-1",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-space-in-the-ancient-broken-road-1",
        "position": [
          375,
          -138,
          0
        ]
      },
      "key": "mume:16634493",
      "map_id": "119310",
      "mmapper_cell": [
        375,
        -138,
        0
      ],
      "name": "Glacier Lake"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:40:10.368Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-29 laptop batch): joining the glacier miniature (13 rooms), the Troll Caves room 119129 and the instance behind Before a Crevice into one instance is real layout work (placing about 20 rooms in the Troll Caves' frame); left for a layout session.
