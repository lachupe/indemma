---
id: "MAPEDIT.1229"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d88efa75e5df160eb0b5b607903eb7eb"
requested_at: "2026-11-25T23:48:51Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 c653ec4efb644d0e the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
stage: "user"
---

# MAPEDIT.1229 — a tiny bit more height is needed to the east

## Request and captured context

```json
{
  "context": {
    "current_room": "99965",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99965"
  },
  "created_at": "2026-11-25T23:48:51Z",
  "description": "a tiny bit more height is needed to the east",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "d88efa75e5df160eb0b5b607903eb7eb",
  "rooms": [
    {
      "authored": {
        "centre": [
          401,
          -79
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
          401,
          -79,
          5.85088300704956
        ]
      },
      "key": "mume:869518",
      "map_id": "99965",
      "mmapper_cell": [
        401,
        -79,
        0
      ],
      "name": "Rocky Plains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:48:56.490Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/batch3-1130, the Trollshaws and the Ettenmoors rim): Rocky Plains 99965's "more height to the east" is the hill over A Dark Cave 7266, the cave's own cell ("a black hole, extending into a hill"): a cave mouth and the land over it belong to the caves track, not this batch. Left open.
