---
id: "MAPEDIT.767"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d8c2d08f6773650a6384ac2627151ec9"
requested_at: "2026-11-14T18:36:47Z"
closed: "2026-12-12"
---

# MAPEDIT.767 — exit down is not drawn

## Request and captured context

```json
{
  "context": {
    "current_room": "12335",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12335"
  },
  "created_at": "2026-11-14T18:36:47Z",
  "description": "exit down is not drawn",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d8c2d08f6773650a6384ac2627151ec9",
  "rooms": [
    {
      "authored": {
        "centre": [
          284,
          -167
        ],
        "frame": "space:hidden-village",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:hidden-village",
        "position": [
          284,
          -167,
          0
        ]
      },
      "key": "mume:7613609",
      "map_id": "12335",
      "mmapper_cell": [
        284,
        -167,
        0
      ],
      "name": "Fishing Platform"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:36:53.063Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Picture check 2026-12-11

Room 12335, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b4/MAPEDIT.767/12335-play-north.png (one orbit view, laptop).

Verdict: retake. Down arrow icon at the south floor edge, but dark; no stairs or hatch is seen. Need a close lit view of the down exit.

Missing view: Down arrow icon at the south floor edge, but dark; no stairs or hatch is seen. Need a close lit view of the down exit.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Down arrow icon at the south floor edge, but dark; no stairs or hatch is seen. Need a close lit view of the down exit.)
