---
id: "MAPEDIT.511"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7218edf2cf3acae57c8849869033b475"
requested_at: "2026-11-07T17:45:13Z"
closed: "2026-12-12"
---

# MAPEDIT.511 — place this room back where it belongs, 1s of 1n and squeeze souther room into it

## Request and captured context

```json
{
  "context": {
    "current_room": "17486",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17486"
  },
  "created_at": "2026-11-07T17:45:13Z",
  "description": "place this room back where it belongs, 1s of 1n and squeeze souther room into it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7218edf2cf3acae57c8849869033b475",
  "rooms": [
    {
      "authored": {
        "centre": [
          184.0,
          -131.0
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
          184.0,
          -131.0,
          -2.0
        ]
      },
      "key": "mume:14520013",
      "map_id": "17486",
      "mmapper_cell": [
        183,
        -131,
        0
      ],
      "name": "The Tunnelcrossing"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): The Tunnelcrossing (17486) back one south of the Meetingroom on storey -1, north half; the Hall of the Hobwill Chief (17487) squeezed into the south half; both lowered a little (506). Undo: drop the lines. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already done on main (hand_20261107_barrows.json). Not staged.

Capture rooms: 17486 17487

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_barrows.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
