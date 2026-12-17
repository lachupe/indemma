---
id: "MAPEDIT.1181"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b9991b39027d3bdda504a9cbeaf2c45f"
requested_at: "2026-11-25T22:30:09Z"
landed: "40b442b0fe87 2026-12-11"
asked_user: "2026-12-16 40b442b0fe87 903d5d38f68bb933 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1181 — the stone is too small to cover the whole hole leading down

## Request and captured context

```json
{
  "context": {
    "current_room": "5620",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5620"
  },
  "created_at": "2026-11-25T22:30:09Z",
  "description": "the stone is too small to cover the whole hole leading down",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "b9991b39027d3bdda504a9cbeaf2c45f",
  "rooms": [
    {
      "authored": {
        "centre": [
          331,
          -67
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          331,
          -67,
          0
        ]
      },
      "key": "mume:16208868",
      "map_id": "5620",
      "mmapper_cell": [
        331,
        -67,
        0
      ],
      "name": "Small Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:30:14.909Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-29 laptop batch): the floorstone over the hidden way down in the Small Chamber 5620 is the way's cover prop, sized by the way-drawing code; no hand field sizes it. Needs a rule/code change (cover sized to the hole) or a model.
Track: FEAT.272 (ways up and down, 2026-11-29)

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
