---
id: "MAPEDIT.765"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c73308b57ad16b1aa035c3327abf298d"
requested_at: "2026-11-14T18:32:17Z"
closed: "2026-12-12"
---

# MAPEDIT.765 — like ALL rooms are missing the actual outer walls, expect for the freaking gate. Palisade is the out

## Request and captured context

```json
{
  "context": {
    "current_room": "13228",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13228"
  },
  "created_at": "2026-11-14T18:32:17Z",
  "description": "like ALL rooms are missing the actual outer walls, expect for the freaking gate. Palisade is the outer guard, but west, east etc of here, this are HUTS. So, please, place back the walls",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c73308b57ad16b1aa035c3327abf298d",
  "rooms": [
    {
      "authored": {
        "centre": [
          339,
          -185
        ],
        "frame": "space:dunlending-hut",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dunlending-hut",
        "position": [
          339,
          -185,
          0
        ]
      },
      "key": "mume:15742969",
      "map_id": "13228",
      "mmapper_cell": [
        339,
        -185,
        0
      ],
      "name": "Entrance to a Village"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:32:22.758Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: the outer walls of the Dunlending village's hut rooms (round houses with the palisade ring) are the village model's (MAPEDIT.552, FIX.440; the user's 764 argues against a second line); no hand line.

## Picture check 2026-12-11

Room 13228, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b4/MAPEDIT.764/13228-play-north.png (one orbit view, laptop).

Verdict: retake. Palisade and huts show in this room, but the neighbouring west/east rooms' outer walls are not seen. Need a village overview.

Missing view: Palisade and huts show in this room, but the neighbouring west/east rooms' outer walls are not seen. Need a village overview.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Palisade and huts show in this room, but the neighbouring west/east rooms' outer walls are not seen. Need a village overview.)
