---
id: "MAPEDIT.1163"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "17b47ed9271e8f02e60760ce8f21323c"
requested_at: "2026-11-23T00:18:14Z"
stage: "shots"
stage_note: "likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit_1123_emyn_swamp.json"
---

# MAPEDIT.1163 — move the exit D and its two rooms 1n and 1nw of this room

## Request and captured context

```json
{
  "context": {
    "current_room": "112096",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112096"
  },
  "created_at": "2026-11-23T00:18:14Z",
  "description": "move the exit D and its two rooms 1n and 1nw of this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "17b47ed9271e8f02e60760ce8f21323c",
  "rooms": [
    {
      "authored": {
        "centre": [
          598,
          -64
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
          598,
          -64,
          3.82133150100708
        ]
      },
      "key": "mume:1358455",
      "map_id": "112096",
      "mmapper_cell": [
        598,
        -64,
        0
      ],
      "name": "Shadowed Crags"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-23T00:18:20.174Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: A. Emyn-nu-Fuin land and layout (route: the Emyn session, on top of MAPEDIT.1148)
Note: layout: move the down exit and its two rooms

## Outcome (2026-11-23)

Branch mapedit/emyn-swamp, spec tools/place_by_hand/mapedit_1123_emyn_swamp.json: 112138 at (598,-63), one north of 112096, and 112141 at (597,-63), one northwest. This replaces arrow move A036, dropped from arrows.json. Undo: drop the two room lines and restore A036. Their slopes down still need the terrain step.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already done on main (mapedit_1123_emyn_swamp.json); slopes need the terrain step. Not staged.

Capture rooms: 112096 112138 112141
