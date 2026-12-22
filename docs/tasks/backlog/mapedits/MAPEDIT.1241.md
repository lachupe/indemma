---
id: "MAPEDIT.1241"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "616eaf0f7e111e1ea16e9ae5982fc0a0"
requested_at: "2026-11-26T21:37:57Z"
superseded_by: "MAPEDIT.227"
closed: "2026-12-21"
---

# MAPEDIT.1241 — may be double ticket, but eentrance west is veeeery high up on the wall

## Request and captured context

```json
{
  "context": {
    "current_room": "113001",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113001"
  },
  "created_at": "2026-11-26T21:37:57Z",
  "description": "may be double ticket, but eentrance west is veeeery high up on the wall",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "616eaf0f7e111e1ea16e9ae5982fc0a0",
  "rooms": [
    {
      "authored": {
        "centre": [
          83.25,
          -70
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          83,
          -70,
          0.332880437374115
        ]
      },
      "key": "mume:8612779",
      "map_id": "113001",
      "mmapper_cell": [
        83,
        -70,
        0
      ],
      "name": "Rocky Deadend"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T21:38:04.637Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Superseded 2026-12-21 by MAPEDIT.227

The same entrance west of 113001, MAPEDIT.227's last user verdict. Audit 2026-12-21, reviewed by Fable.
