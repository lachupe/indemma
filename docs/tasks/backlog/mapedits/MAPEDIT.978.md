---
id: "MAPEDIT.978"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c86c4fab97261e8944aeaaadd18ca65b"
requested_at: "2026-11-17T22:23:46Z"
closed: "2026-12-12"
---

# MAPEDIT.978 — the ladder is flickering

## Request and captured context

```json
{
  "context": {
    "current_room": "14532",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14532"
  },
  "created_at": "2026-11-17T22:23:46Z",
  "description": "the ladder is flickering",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c86c4fab97261e8944aeaaadd18ca65b",
  "rooms": [
    {
      "authored": {
        "centre": [
          336,
          -172
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          336,
          -172,
          4.74354600906372
        ]
      },
      "key": "mume:12078395",
      "map_id": "14532",
      "mmapper_cell": [
        336,
        -172,
        0
      ],
      "name": "A Wooded Ridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:23:51.290Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Track: FEAT.272 (ways up and down, 2026-11-29)

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): block B10 (ways up and down: the plate and its hole; BLOCKS.md names this very plate, 14532) and B8 (flicker). Not coded here; left open for the Caves session.

## Root cause (2026-12-02)

Covered by FIX.795, FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Picture check 2026-12-11

Room 14532, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b5/MAPEDIT.978/14532-play-north.png (one orbit view, laptop).

Verdict: retake. Ladder is not readable in one still; flicker needs a close view or a frame sequence at the ladder.

Missing view: Ladder is not readable in one still; flicker needs a close view or a frame sequence at the ladder.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Ladder is not readable in one still; flicker needs a close view or a frame sequence at the ladder.)
