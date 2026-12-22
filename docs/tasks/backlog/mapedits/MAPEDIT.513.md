---
id: "MAPEDIT.513"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c5bc3e18605d9cce690a91305ada6b48"
requested_at: "2026-11-07T17:46:43Z"
closed: "2026-12-12"
---

# MAPEDIT.513 — and place this room and its child to the south right below the upper room

## Request and captured context

```json
{
  "context": {
    "current_room": "17503",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17503"
  },
  "created_at": "2026-11-07T17:46:43Z",
  "description": "and place this room and its child to the south right below the upper room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c5bc3e18605d9cce690a91305ada6b48",
  "rooms": [
    {
      "authored": {
        "centre": [
          186.0,
          -132.0
        ],
        "frame": "space:the-catacombs",
        "size": [
          1.0,
          1.0
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-catacombs",
        "position": [
          186.0,
          -132.0,
          -3.0
        ]
      },
      "key": "mume:60306",
      "map_id": "17503",
      "mmapper_cell": [
        185,
        -134,
        0
      ],
      "name": "The Crypt"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): The Crypt (17503) right under Under the Barrel (184,-132,-3), The Catacombs by the Broken Door (17504) south of it, and The Catacombs (17518) one west with it so they still meet. Undo: drop the lines. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already done on main (hand_20261107_barrows.json). Not staged.

Capture rooms: 17503 17504

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_barrows.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
