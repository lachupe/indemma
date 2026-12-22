---
id: "MAPEDIT.1185"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "57831b0b40c0791872a610383d34eaf6"
requested_at: "2026-11-25T22:33:34Z"
closed: "2026-12-11"
---

# MAPEDIT.1185 — this specific hut needs a better model. It used to be a main entrance to the chapel. We might actual

## Request and captured context

```json
{
  "context": {
    "current_room": "5704",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5704"
  },
  "created_at": "2026-11-25T22:33:34Z",
  "description": "this specific hut needs a better model. It used to be a main entrance to the chapel. We might actually just make one icon for the tower / chapel here. with exits west and south. southern leads into the same instasnce, but has no actual entrance. The exit north into the instance is collapsed",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "57831b0b40c0791872a610383d34eaf6",
  "rooms": [
    {
      "authored": {
        "centre": [
          325,
          -74
        ],
        "frame": "space:the-entrance-hall-of-the-temple",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          325,
          -75,
          1.68241310119629
        ]
      },
      "key": "mume:9229105",
      "map_id": "5704",
      "mmapper_cell": [
        325,
        -74,
        0
      ],
      "name": "The Entrance Hall of the Temple"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:33:40.055Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Left open (taste and a model). (The question is under `## Question for the user`.)

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Answer 2026-12-08

The question: Should 5704's hut be replaced by one tower-and-chapel model standing on Among the Ruins 5705 with the ways west and south, and which installed temple or chapel model should it be?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Not quite, the model is 1N of the 5705. It turned out that this hut is part of the second entrance into the same temple, just the hallway is broken insode. The hut room should be placed into the same instance, just without further exit norther leading deeper. The hut is not needed., We need a model with two entrances, placed 1n
