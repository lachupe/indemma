---
id: "MAPEDIT.512"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9a7dce89473c0b7cde544d5f9c74a7fa"
requested_at: "2026-11-07T17:46:22Z"
closed: "2026-12-12"
---

# MAPEDIT.512 — place this room right below upper room. Also this whole place is NOT a legendhome. I mean all rooms 

## Request and captured context

```json
{
  "context": {
    "current_room": "17502",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17502"
  },
  "created_at": "2026-11-07T17:46:22Z",
  "description": "place this room right below upper room. Also this whole place is NOT a legendhome. I mean all rooms in the radius of like 20 rooms in every direction. All of the underground rooms here are one instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9a7dce89473c0b7cde544d5f9c74a7fa",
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
        "storey": -2
      },
      "display": {
        "frame": "space:the-catacombs",
        "position": [
          186.0,
          -132.0,
          -2.0
        ]
      },
      "key": "mume:8277607",
      "map_id": "17502",
      "mmapper_cell": [
        185,
        -133,
        0
      ],
      "name": "Under the Barrel"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): Under the Barrel (17502) right under the Ventilation Room, (184,-132,-2). The legend's home: the follow-up's model entrance (e4343b533) makes the Catacombs an instance (the shipped layer still had the door look). Undo: drop the line. Visual acceptance: pending.

Capture rooms: 17502

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_barrows.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
