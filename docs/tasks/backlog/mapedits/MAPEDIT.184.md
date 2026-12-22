---
id: "MAPEDIT.184"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "634fc3a842abcf21da84a7b7454ab446"
requested_at: "2026-10-31T12:01:14Z"
superseded_by: "MAPEDIT.183"
closed: "2026-12-21"
---

# MAPEDIT.184 — yes, this is one big legendhome. Merge all rooms to the west to this legendhome and preferably "hide

## Request and captured context

```json
{
  "context": {
    "current_room": "17262",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17262"
  },
  "created_at": "2026-10-31T12:01:14Z",
  "description": "yes, this is one big legendhome. Merge all rooms to the west to this legendhome and preferably \"hide\" it from the visible part of the city. Just one home",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "634fc3a842abcf21da84a7b7454ab446",
  "rooms": [
    {
      "authored": {
        "centre": [
          24.0,
          -45.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          24.0,
          -45.0,
          0.0
        ]
      },
      "key": "fp:1fb527c3066a",
      "map_id": "17262",
      "mmapper_cell": [
        24,
        -45,
        0
      ],
      "name": "Marble Archway"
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

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. As MAPEDIT.183: one home, hidden from the city. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Review round 1: as MAPEDIT.183 (one home, the way in a plain doorway).

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): as MAPEDIT.183: one hidden home, the way in only the archway side door, no roofed house in the city. Undo: drop the facing line in hand_20261031_blue_mountains.json. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already merged into one hidden home on main (hand_20261031_blue_mountains.json); no new edit. Not staged.

Capture rooms: 17262 102653

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261031_blue_mountains.json

## Superseded 2026-12-21 by MAPEDIT.183

The same legend home. Audit 2026-12-21, reviewed by Fable.
