---
id: "MAPEDIT.1170"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "742ee42ea5f38b42368d33a6f8a98400"
requested_at: "2026-11-25T22:17:43Z"
stage: "shots"
branch: "mapedit/land-300-1201"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1170 — well, it turns out there is not much place for the castle to the east. It's icon has to be down scal

## Request and captured context

```json
{
  "context": {
    "current_room": "5567",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5567"
  },
  "created_at": "2026-11-25T22:17:43Z",
  "description": "well, it turns out there is not much place for the castle to the east. It's icon has to be down scale and placed on the right side of this very room space. squeezed in with this room",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "742ee42ea5f38b42368d33a6f8a98400",
  "rooms": [
    {
      "authored": {
        "centre": [
          320,
          -73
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
          320,
          -73,
          0.866593062877655
        ]
      },
      "key": "mume:776438",
      "map_id": "5567",
      "mmapper_cell": [
        320,
        -73,
        0
      ],
      "name": "Before the Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:17:48.402Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): the fort's gate model at Before the Gate 5567 down to 8 across (half the room, from 16) and all of its depth inside the room (sized_front 1.0, from 0.25): it fills the east half of 5567 against its east side and no longer reaches into the cell east (tools/place_by_hand/mapedit_1201_before_the_gate.json, the Portal mume:776438 east of space:the-last-bridge-fortress). A body coming out of the fort stands before it (MAPEDIT.1112).
