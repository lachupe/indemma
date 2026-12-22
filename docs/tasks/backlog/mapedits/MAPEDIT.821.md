---
id: "MAPEDIT.821"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3e793c6a80d0e004d86cd3a3b548b10b"
requested_at: "2026-11-15T01:00:40Z"
closed: "2026-12-12"
---

# MAPEDIT.821 — move this room back to its neighbours W W S

## Request and captured context

```json
{
  "context": {
    "current_room": "11583",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11583"
  },
  "created_at": "2026-11-15T01:00:40Z",
  "description": "move this room back to its neighbours W W S",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3e793c6a80d0e004d86cd3a3b548b10b",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -188
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 2
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          217,
          -188,
          2
        ]
      },
      "key": "fp:69525991e222",
      "map_id": "11583",
      "mmapper_cell": [
        217,
        -184,
        0
      ],
      "name": "On the Roofs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:00:56.284Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): On the Roofs 11583 stands one east of Atop the Roof 11582 (215,-189, storey 2); its ways up (Tower-Roof 11586) and down (Old Tower Street 11528) now leave a gap.
Batch: tools/place_by_hand/hand_20261115_tharbad.json (spec hand-20261115-tharbad); undo: drop its line. Visual acceptance: pending.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 11583 now sits on the roof platform joined to its neighbours west and south, but a bent stone beam floats from its north-east corner across the street to the east roofs, and dark stepped slabs stand outside the town wall to the north. Unsure the placement is what was meant.

Look at: room 11583 north-east corner and beyond the north wall: 11583-play-north.png, 11583-overview.png

Pictures:
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.821/11583-play-north.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.821/11583-play-south.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.821/11583-overview.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.821/11583-close.png

Capture rooms: 11583

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261115_tharbad.json; BUT stage_note: verification 2026-11-16: failed, see the record
- the branch field was: mapedit/batch-1115@17695259f

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
