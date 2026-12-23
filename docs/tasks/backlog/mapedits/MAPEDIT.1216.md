---
id: "MAPEDIT.1216"
kind: "mapedit"
status: "blocked"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dcd4a59f01e1316f10be7f73e84ba81d"
requested_at: "2026-11-25T23:29:13Z"
---

# MAPEDIT.1216 — Hmm, huge black portal is missing. What is it actually?

## Request and captured context

```json
{
  "context": {
    "current_room": "119701",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119701"
  },
  "created_at": "2026-11-25T23:29:13Z",
  "description": "Hmm, huge black portal is missing. What is it actually?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "dcd4a59f01e1316f10be7f73e84ba81d",
  "rooms": [
    {
      "authored": {
        "centre": [
          364,
          -12
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          364,
          -12,
          -1
        ]
      },
      "key": "mume:14926117",
      "map_id": "119701",
      "mmapper_cell": [
        364,
        -11,
        0
      ],
      "name": "Before a Great Portal"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:29:18.458Z"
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

- Room 119701 "Before a Great Portal" (the Trollshaws, TUNNEL, SUPER_MOB): the portal, "forged from seven massive stone blocks tethered together by iron bars and rusted bolts", with four iron rings, "blocks the northern exit from the cave"; down (FALL) is the tunnel into the Ettenmoors depths.
- Its north exit is flagged UNMAPPED with no target (data/map/rooms/119.txt), and doors are drawn from mapped exits, so nothing stands there.
- Reply: it is the troll gate in the north wall; a hand prop is needed to show it.

### Remaining task

Place a closed gate on the north side of 119701 (hand way/door line with an installed stone gate piece; if none fits, file a model request via skill indemma-request-model); confirm in a picture.

## Status 2026-12-23

Looked into today; it waits on a model: a black portal of seven stone blocks. stand-in next_cave_door_iron 3.4 m on the north wall; no request row for the real portal in docs/model-requests.md

## Model approved 2026-12-24

The user approved the new model for this place: "Yes" (MAPEDIT.731: "Yes, both", the cot and the floor hole). Being made with Meshy; branch mapedit/model-requests-1223.
