---
id: "MAPEDIT.940"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "056a1a8a16457d644c261d83ec09a8a9"
requested_at: "2026-11-17T15:25:11Z"
closed: "2026-12-12"
---

# MAPEDIT.940 — the lid is open when i look west from here. We got to increasse the distance where it is drawn

## Request and captured context

```json
{
  "context": {
    "current_room": "9229",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9229"
  },
  "created_at": "2026-11-17T15:25:11Z",
  "description": "the lid is open when i look west from here. We got to increasse the distance where it is drawn",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "056a1a8a16457d644c261d83ec09a8a9",
  "rooms": [
    {
      "authored": {
        "centre": [
          448,
          -85
        ],
        "frame": "space:goblin-town",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:goblin-town",
        "position": [
          448,
          -85,
          0
        ]
      },
      "key": "mume:12606457",
      "map_id": "9229",
      "mmapper_cell": [
        448,
        -85,
        0
      ],
      "name": "Tunnel Bend"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T15:25:17.248Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Retake 2026-12-11

The verifier could not answer from the pictures (tools/verify_tickets.py apply): this high orbit view looks down on the tunnel with the cave lid open and mostly black; cannot show what the player sees looking west at eye height
Missing view: room 9229, eye height from inside looking west, down the tunnel

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (this high orbit view looks down on the tunnel with the cave lid open and mostly black; cannot show what the player sees looking west at eye height)
