---
id: "MAPEDIT.487"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "29854986aca7edb2b78d8b96a2bd631d"
requested_at: "2026-11-07T17:23:03Z"
closed: "2026-12-12"
---

# MAPEDIT.487 — this exit south deserves a note, where it leads to

## Request and captured context

```json
{
  "context": {
    "current_room": "11646",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11646"
  },
  "created_at": "2026-11-07T17:23:03Z",
  "description": "this exit south deserves a note, where it leads to",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "29854986aca7edb2b78d8b96a2bd631d",
  "rooms": [
    {
      "authored": {
        "centre": [
          225.0,
          -195.0
        ],
        "frame": "space:the-dungeons-of-tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dungeons-of-tharbad",
        "position": [
          225.0,
          -195.0,
          0.0
        ]
      },
      "key": "mume:10549680",
      "map_id": "11646",
      "mmapper_cell": [
        225,
        -195,
        0
      ],
      "name": "The Catacombs"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: a small label naming where a way out leads is FEAT.325 (with MAPEDIT.491, 908).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 11646 "The Catacombs" (Tharbad, WATER, data/map/rooms/011.txt): pillars out of the water; exits north 11645, south 11596 (The Greyflood, WATER), east 11647.
- Reply: the south way goes out to the Greyflood, the river.
- FEAT.325 (open) already collects this wish: an archway in the wall and a small label naming where a way out of a place leads (MAPEDIT.487, 491, 908). Nothing more is filed here.
