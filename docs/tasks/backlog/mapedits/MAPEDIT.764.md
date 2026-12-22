---
id: "MAPEDIT.764"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea7d8f6c9c3d815cbae217d5f5cee495"
requested_at: "2026-11-14T18:31:15Z"
closed: "2026-12-12"
---

# MAPEDIT.764 — double palisade to the noth. No gate or exit in the first palisade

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
  "created_at": "2026-11-14T18:31:15Z",
  "description": "double palisade to the noth. No gate or exit in the first palisade",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ea7d8f6c9c3d815cbae217d5f5cee495",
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
    "received_at": "2026-11-14T18:31:21.077Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Picture check 2026-12-11

Room 13228, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b4/MAPEDIT.764/13228-play-north.png (one orbit view, laptop).

Verdict: pass. North palisade is a single line with a gate frame in the middle; no double palisade seen.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.

Picture check verdict at the time: pass (North palisade is a single line with a gate frame in the middle; no double palisade seen.)
