---
id: "MAPEDIT.510"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "54adb2c6833748701f76d5cfbc990add"
requested_at: "2026-11-07T17:44:50Z"
closed: "2026-12-12"
---

# MAPEDIT.510 — and squeeze this room into the souther one

## Request and captured context

```json
{
  "context": {
    "current_room": "17496",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17496"
  },
  "created_at": "2026-11-07T17:44:50Z",
  "description": "and squeeze this room into the souther one",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "54adb2c6833748701f76d5cfbc990add",
  "rooms": [
    {
      "authored": {
        "centre": [
          186.0,
          -131.0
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
          186.0,
          -131.0,
          -1.0
        ]
      },
      "key": "mume:5587261",
      "map_id": "17496",
      "mmapper_cell": [
        185,
        -131,
        0
      ],
      "name": "The Tunnel"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): The Tunnel (17496) squeezed into the north half of the Ventilation Room's cell. Undo: drop the line. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already done on main (hand_20261107_barrows.json). Not staged.

Capture rooms: 17496

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_barrows.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
