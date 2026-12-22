---
id: "MAPEDIT.477"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0db8dfc840da4643be8e8868354a52e1"
requested_at: "2026-11-07T17:15:27Z"
closed: "2026-12-16"
---

# MAPEDIT.477 — this room is also sinking

## Request and captured context

```json
{
  "context": {
    "current_room": "11502",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11502"
  },
  "created_at": "2026-11-07T17:15:27Z",
  "description": "this room is also sinking",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0db8dfc840da4643be8e8868354a52e1",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.0,
          -196.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216.0,
          -196.0,
          0.0
        ]
      },
      "key": "mume:2264877",
      "map_id": "11502",
      "mmapper_cell": [
        216,
        -197,
        0
      ],
      "name": "The Sharp Knife Alley"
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

Triage 2026-11-14 (arch): needs a look, put back open. The Sharp Knife Alley 11502 stands at 216,-196 by hand (MAPEDIT.419's south block one north); what sinks it is not in the hand data (the 11-07 triage proposed a hand elevation). Off-screen captures show the data collection dialog over the room today (FIX.514); after it, a capture of 11502 decides between a hand raise and a FIX.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: closed as stale. Nothing matching found on main (walls, surfaces and layout were rewritten since the request); a fresh report with a picture opens a fresh ticket.
