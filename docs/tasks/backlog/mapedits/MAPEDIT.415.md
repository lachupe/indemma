---
id: "MAPEDIT.415"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0be5b3cd1bbd797019ef0d5f654fa40d"
requested_at: "2026-11-07T01:21:08Z"
closed: "2026-12-12"
---

# MAPEDIT.415 — this should be a hill! and western room should have a "drawn on its western side

## Request and captured context

```json
{
  "context": {
    "current_room": "11781",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11781"
  },
  "created_at": "2026-11-07T01:21:08Z",
  "description": "this should be a hill! and western room should have a \"drawn on its western side",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0be5b3cd1bbd797019ef0d5f654fa40d",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -175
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
          248,
          -175,
          0.529679000377655
        ]
      },
      "key": "mume:14097074",
      "map_id": "11781",
      "mmapper_cell": [
        248,
        -175,
        0
      ],
      "name": "Small Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:21:13.767Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.376.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.376 (open); stays open until that fix lands.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

The hill half is block B7 (FIX.376, rooms named as hills on flat land); the side half is block B4 (a no-exit side that must read closed: 11781 west has no exit, edges.json kind closed). Both left for the Caves session.

(The question is under `## Question for the user`.)

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Answer 2026-12-08

The question: The words "western room should have a \"drawn on its western side" miss a word - what should be drawn on the west side of the room west of Small Hill (11738)?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Entrance i guess. i think this ticket is done

## Closed 2026-12-11 (mapedit close pass)

The user's answer of 2026-12-08 above: 'i think this ticket is done'. The hill half of the ask (Small Hill 11781 should be a hill) stays with FIX.798, the land-follows-words root cause. Closed on the user's word.
