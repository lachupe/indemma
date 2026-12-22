---
id: "MAPEDIT.1233"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "75d6712c1ad595599f677dbd56210747"
requested_at: "2026-11-25T23:56:31Z"
closed: "2026-12-21"
---

# MAPEDIT.1233 — landing takes too much space, looks like a bridge. Or may be thats ok

## Request and captured context

```json
{
  "context": {
    "current_room": "118302",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118302"
  },
  "created_at": "2026-11-25T23:56:31Z",
  "description": "landing takes too much space, looks like a bridge. Or may be thats ok",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "75d6712c1ad595599f677dbd56210747",
  "rooms": [
    {
      "authored": {
        "centre": [
          362,
          -113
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
          362,
          -113,
          1.36379075050354
        ]
      },
      "key": "mume:6390996",
      "map_id": "118302",
      "mmapper_cell": [
        362,
        -113,
        0
      ],
      "name": "Small Landing"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:56:36.718Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): left open: the user's own words leave it undecided ("Or may be thats ok"). (The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: Should Small Landing 118302 be drawn smaller (how much of its cell), or is it right as it is?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> May be, though it connects south and north, so possibly is ok. CLose the ticket
