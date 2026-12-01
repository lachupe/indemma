---
id: "MAPEDIT.1112"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "779fefc2946404346f9b55335bab540a"
requested_at: "2026-11-20T00:13:11Z"
stage: "shots"
branch: "mapedit/land-300-1201"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1112 — something is off with eastern room and this icon. When leaving the castle and going into THIS room, 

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
  "created_at": "2026-11-20T00:13:11Z",
  "description": "something is off with eastern room and this icon. When leaving the castle and going into THIS room, i end up being drawn inside the castle gate",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "779fefc2946404346f9b55335bab540a",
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
          0.87890625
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
    "received_at": "2026-11-20T00:13:21.443Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): icon wrong kind or size (special objects): the class is FEAT.287; fixed with it.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): the cause fixed in the walker: a body coming in by a way whose model a hand sized (`sized`, here the fort's gate at Before the Gate 5567 east) stood at the side's spot, PLAYER_INSET from the middle, and the model reaches into the room by its `sized_front`, so the body stood inside it. Now Walker.spot_in_room() stands it before that model's door (LocalSpaceRoot.side_door_front(), which takes the model's depth as `sized`, as side_door_stand() places it) for every hand-sized way; tests/space_verbs_smoke.gd checks it. With MAPEDIT.1170 (same room).
