---
id: "MAPEDIT.740"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bbf81066d023a1a46cfe8190f25b548a"
requested_at: "2026-11-14T16:16:52Z"
closed: "2026-12-12"
---

# MAPEDIT.740 — in the rooms there are no openings towards the stairs direction. We had this solved once! If there i

## Request and captured context

```json
{
  "context": {
    "current_room": "5425",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5425"
  },
  "created_at": "2026-11-14T16:16:52Z",
  "description": "in the rooms there are no openings towards the stairs direction. We had this solved once! If there is an exit down and it's neighbour is in the room next to us, place stairs in one of the room and opening in the other",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bbf81066d023a1a46cfe8190f25b548a",
  "rooms": [
    {
      "authored": {
        "centre": [
          294,
          -81
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-hollow-ridge",
        "position": [
          294,
          -81,
          -1.30434787273407
        ]
      },
      "key": "mume:1392327",
      "map_id": "5425",
      "mmapper_cell": [
        296,
        -87,
        0
      ],
      "name": "A Stone Staircase"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:16:58.007Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Not a hand edit: the layout already chains the three Stone Staircases U E (MAPEDIT.698 hand lines, hand-20261114-hollow-ridge). The missing opening in the wall toward a neighbour up or down beside the room is a rule: block B10 (ways up and down) and FEAT.272 S3 ("openings for the exits!"). Left for that track.

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
