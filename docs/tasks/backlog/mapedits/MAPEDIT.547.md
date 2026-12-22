---
id: "MAPEDIT.547"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c8c2eee4636823093a880b3345f80aad"
requested_at: "2026-11-09T23:02:19Z"
closed: "2026-12-12"
---

# MAPEDIT.547 — bug, in this room character actually sinks and stand onm the bottom of the river

## Request and captured context

```json
{
  "context": {
    "current_room": "13155",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13155"
  },
  "created_at": "2026-11-09T23:02:19Z",
  "description": "bug, in this room character actually sinks and stand onm the bottom of the river",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c8c2eee4636823093a880b3345f80aad",
  "rooms": [
    {
      "authored": {
        "centre": [
          330.0,
          -167.0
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
          330.0,
          -167.0,
          1.39180433750153
        ]
      },
      "key": "mume:12204610",
      "map_id": "13155",
      "mmapper_cell": [
        330,
        -167,
        0
      ],
      "name": "Riverbed of a Tributary"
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

## Fable review note, 2026-11-11

Needs a readings_water / readings_ground row, then the bake (FIX.444); the wrong layer for a hand edit. Source: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md finding 9.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): the sinking is gone at its source: FIX.497 (bake/wade.py shallows()) and FIX.509 (walked_beds(), the last write to the land) hold every walked spot of a SHALLOW room at most wading depth (0.7) under the drawn water; on the last bake Riverbed of a Tributary 13155 has its bed at 4.92 under a sheet of 5.62 at its middle and all four arrival spots (0.70), and tools/walk_depth.py counts 1 room over (the pier 110713). Staged shots. What is left is the look: the words ("pathetic flow", "trickle of muddy water") want a shallower, narrower stream than SHALLOW's one depth and width, the same gap as MAPEDIT.548 (FIX.444, water rows).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: already on main, evidence in the record (map-edit worker 2026-12-01)

## Picture check 2026-12-11

Room 13155, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b3/MAPEDIT.547/13155-play-north.png (one orbit view, laptop).

Verdict: retake. Top-down shows the marker on the water; cannot tell if it sinks to the bed. Need a side view at water level.

Missing view: Top-down shows the marker on the water; cannot tell if it sinks to the bed. Need a side view at water level.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Top-down shows the marker on the water; cannot tell if it sinks to the bed. Need a side view at water level.)
