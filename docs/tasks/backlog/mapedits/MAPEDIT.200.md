---
id: "MAPEDIT.200"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3ba141352a40469e8553e9bf792e383d"
requested_at: "2026-10-31T12:25:46Z"
closed: "2026-12-12"
---

# MAPEDIT.200 — Seen from Bleak Plains #727 (exits [south] (door/hidden: bushytangle), west): Amon Othar #728, the r

## Request and captured context

```json
{
  "context": {
    "current_room": "727",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "current",
    "source": "chat (Claude session, typed by user, not in-game mrequest)",
    "viewed_room": "727"
  },
  "created_at": "2026-10-31T12:25:46Z",
  "description": "Seen from Bleak Plains #727 (exits [south] (door/hidden: bushytangle), west): Amon Othar #728, the room south of 727 (the hilltop inside the hedgerow) has TWO down exits drawn. (1) The old ruins entrance: it fits well, but it still floats, so ground it. (2) The circle of stones, also drawn as a down exit. Only one down exit should exist. Keep the ruins as the down exit. The stone circle is scenery from 727's description ('atop this hill, a circle of stones... carvings') and should stay as a monument, not an exit marker. Find out why it got a second down-exit model (duplicate-exit placement bug?).",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3ba141352a40469e8553e9bf792e383d",
  "rooms": [
    {
      "authored": {
        "centre": [
          49.0,
          -43.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          49.0,
          -43.0,
          0.0
        ]
      },
      "key": "mume:6421537",
      "map_id": "727",
      "mmapper_cell": [
        49,
        -43,
        0
      ],
      "name": "Bleak Plains"
    },
    {
      "authored": {
        "centre": [
          49.0,
          -44.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          49.0,
          -44.0,
          0.0
        ]
      },
      "key": "mume:5334296",
      "map_id": "728",
      "mmapper_cell": [
        49,
        -44,
        0
      ],
      "name": "Amon Othar"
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

Not done in the 2026-10-31 batch: why Amon Othar 728 draws a second down exit (the stone circle) next to the ruins entrance needs a look at the way builder; the ruins entrance floating too. Open.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): Amon Othar 728 keeps one way down, the ruined entrance, moved to the level hilltop north-east of the middle inside the ring; the slab of the ring's centre (baked stone_blocks, labelled tombstone, which read as a second hatch) moved to the ring's west side; the 12 stones unchanged (spec hand_20261107_e1_blue_mountains.json, 728 line). The after capture shows the ruin on the flat and the slab apart. Whether it still floats at close range was not looked at beyond the review capture. Undo: drop the 728 line. Visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

Capture rooms: 727, 728

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_e1_blue_mountains.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
