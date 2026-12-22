---
id: "MAPEDIT.1182"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a9f1dd47c8b75d3830528556f750e1f9"
requested_at: "2026-11-25T22:31:03Z"
closed: "2026-12-11"
---

# MAPEDIT.1182 — i think the archway in this room is supposed to stand south and be collapsed by the debris. there us

## Request and captured context

```json
{
  "context": {
    "current_room": "5622",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5622"
  },
  "created_at": "2026-11-25T22:31:03Z",
  "description": "i think the archway in this room is supposed to stand south and be collapsed by the debris. there used to be a way, but it is broken",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "a9f1dd47c8b75d3830528556f750e1f9",
  "rooms": [
    {
      "authored": {
        "centre": [
          330,
          -68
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
          330,
          -68,
          0
        ]
      },
      "key": "mume:11107817",
      "map_id": "5622",
      "mmapper_cell": [
        330,
        -68,
        0
      ],
      "name": "Dark Hallway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:31:08.922Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-29 laptop batch): the Dark Hallway 5622 already draws ornamented stone chunks south; a collapsed archway choked by debris on the south side needs a prop or model that no rule or hand field places (side lines are for outdoor closed sides only). Needs a model request or a rule.

Waits on model: module:numenorean-arch-ruined (docs/model-requests.md; this ticket added to its row 2026-12-01). Worker me-1201d: 5622's words: "the hallway is choked by debris ... a wall and a part of the ceiling had once collapsed here ... a few are curved as if they had once been parts of an arched structure": the ruined arch on the south side with the cave-in rubble (`prop:cave-rubble-collapse`) heaped in it.
