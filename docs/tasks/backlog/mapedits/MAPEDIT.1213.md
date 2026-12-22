---
id: "MAPEDIT.1213"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1927110a611261a16eef68563510001d"
requested_at: "2026-11-25T23:27:35Z"
closed: "2026-12-12"
---

# MAPEDIT.1213 — place this rooms above the down exit

## Request and captured context

```json
{
  "context": {
    "current_room": "109749",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109749"
  },
  "created_at": "2026-11-25T23:27:35Z",
  "description": "place this rooms above the down exit",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "1927110a611261a16eef68563510001d",
  "rooms": [
    {
      "authored": {
        "centre": [
          362,
          -18
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -5
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          362,
          -18,
          -5
        ]
      },
      "key": "mume:4854282",
      "map_id": "109749",
      "mmapper_cell": [
        362,
        -18,
        0
      ],
      "name": "Unfinished Troll Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:27:41.028Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): tried by hand lines: the strip 109749-109756 has two vertical ways (down to 109685, up to 109757) that cannot both meet; the rules already fall it back; needs a decision which way gives. Not staged.

Track: FEAT.272 (ways up and down, 2026-11-29)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
