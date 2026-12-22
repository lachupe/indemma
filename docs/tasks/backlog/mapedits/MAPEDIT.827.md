---
id: "MAPEDIT.827"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dd0796efe506a048acf4370451d025e4"
requested_at: "2026-11-15T01:02:39Z"
closed: "2026-12-12"
---

# MAPEDIT.827 — remove this stupid black gate like thing. The gate is the whole room to the south

## Request and captured context

```json
{
  "context": {
    "current_room": "11215",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11215"
  },
  "created_at": "2026-11-15T01:02:39Z",
  "description": "remove this stupid black gate like thing. The gate is the whole room to the south",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dd0796efe506a048acf4370451d025e4",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -186
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213,
          -186,
          0
        ]
      },
      "key": "mume:3676553",
      "map_id": "11215",
      "mmapper_cell": [
        213,
        -186,
        0
      ],
      "name": "Outside the North Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:02:54.224Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The gatehouse prop urgent_town_gatehouse_mannish is taken out of Outside the North Gate 11215 (the gate is the room south of it).
Batch: tools/place_by_hand/hand_20261115_tharbad.json; undo: put back the prop line in the room's `hand`. Visual acceptance: pending.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> A dark blue-grey door leaf still stands in the gatehouse arch on 11215's south side, smaller than the arch and in front of it: it reads as the black gate-like thing. The ring wall also has a gap with a low hedge beside the gatehouse.

Look at: room 11215 south side: 11215-side-south.png, 11215-close.png

Pictures:
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.827/11215-play-south.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.827/11215-side-south.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.827/11215-overview.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.827/11215-close.png

Capture rooms: 11215

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261115_tharbad.json; BUT stage_note: verification 2026-11-16: failed, see the record
- the branch field was: fix/town-gates

## Handoff / resume (2026-12-10, fix/flying-doors)

On main 2da5f9ba54 (11215-s.png): 11215:south|11543:north is a secret plank leaf 1.1 x 2.6 between the gatehouse's two wall blocks
(course:building_back, flanks 2.69 both): held, not floating. The ask is which room is the gate (11543): Tharbad's city course and door
reading, not a door piece's holder; no change in fix/flying-doors. Seen: a large dark slanted slab hanging east of the gatehouse (11215-s.png
right, 11215-n.png top left), not a door row; unexamined.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
