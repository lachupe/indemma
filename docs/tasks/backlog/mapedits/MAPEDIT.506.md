---
id: "MAPEDIT.506"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5caf0989b45c817b57c2b1add6023513"
requested_at: "2026-11-07T17:42:52Z"
closed: "2026-12-12"
---

# MAPEDIT.506 — what is the problem with rendering rooms which are slightly lower then current room? room to the sou

## Request and captured context

```json
{
  "context": {
    "current_room": "17485",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17485"
  },
  "created_at": "2026-11-07T17:42:52Z",
  "description": "what is the problem with rendering rooms which are slightly lower then current room? room to the south should be like that - lowering, but still rendered while the player is in this room.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5caf0989b45c817b57c2b1add6023513",
  "rooms": [
    {
      "authored": {
        "centre": [
          184.0,
          -130.0
        ],
        "frame": "space:the-catacombs",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-catacombs",
        "position": [
          184.0,
          -130.0,
          -1.0
        ]
      },
      "key": "mume:12327184",
      "map_id": "17485",
      "mmapper_cell": [
        183,
        -130,
        0
      ],
      "name": "The Meetingroom"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): The Tunnelcrossing (17486) back on the tunnels' storey -1 (338's storey down taken back) and lowered within it by `elevation` -1.4 (layout_hand.json), so it is drawn from the Meetingroom. Undo: drop the lines and the elevation. Visual acceptance: pending.

Capture rooms: 17485

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_barrows.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
