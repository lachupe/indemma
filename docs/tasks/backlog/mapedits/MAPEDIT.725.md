---
id: "MAPEDIT.725"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ba5df548b2a5adec6cde3d99dc29fc9c"
requested_at: "2026-11-14T15:55:17Z"
closed: "2026-12-12"
---

# MAPEDIT.725 — move this room E N, together with rooms E and E N of it

## Request and captured context

```json
{
  "context": {
    "current_room": "4599",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4599"
  },
  "created_at": "2026-11-14T15:55:17Z",
  "description": "move this room E N, together with rooms E and E N of it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ba5df548b2a5adec6cde3d99dc29fc9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          234,
          -83
        ],
        "frame": "space:cellar-of-a-citadel",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:cellar-of-a-citadel",
        "position": [
          234,
          -83,
          0
        ]
      },
      "key": "mume:13822303",
      "map_id": "4599",
      "mmapper_cell": [
        234,
        -83,
        0
      ],
      "name": "Crypts of a Citadel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T15:55:23.116Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114): Crypts of a Citadel 4599, the Crypts 4600 east of it and Deep inside the Crypts 4601 are moved together one cell east and one north inside the cellar instance (4599 235,-82; 4600 236,-82; 4601 236,-81; spec tools/place_by_hand/hand_20261114_mreq_citadel_crypts.json); the cellar 4598 (234,-82) now stands right west of 4599, where its east way leads. Undo: drop the spec's three lines. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 4599 with its east and north-east rooms is drawn, but whether the group moved 1e 1n cannot be told from pictures.

Look at: compare 4599's cell with the move asked

Pictures:
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.725/4599-play-north.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.725/4599-play-south.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.725/4599-overview.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.725/4599-close.png

Capture rooms: 4599

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261114_mreq_citadel_crypts.json; BUT stage_note: verification 2026-11-15: failed, see
- the branch field was: mapedit/batch-mreq-1114

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
