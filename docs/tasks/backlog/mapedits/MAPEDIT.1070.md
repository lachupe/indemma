---
id: "MAPEDIT.1070"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "64ed9f52452089660e8931c1ba086b6b"
requested_at: "2026-11-19T01:03:45Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:59:22Z"}
---

# MAPEDIT.1070 — this area shoud fit well into the world, i mean from here to there E E S S S, all rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "107275",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107275"
  },
  "created_at": "2026-11-19T01:03:45Z",
  "description": "this area shoud fit well into the world, i mean from here to there E E S S S, all rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "64ed9f52452089660e8931c1ba086b6b",
  "rooms": [
    {
      "authored": {
        "centre": [
          570,
          -76
        ],
        "frame": "space:secret-clearing",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:secret-clearing",
        "position": [
          570,
          -76,
          0
        ]
      },
      "key": "mume:14360760",
      "map_id": "107275",
      "mmapper_cell": [
        570,
        -76,
        0
      ],
      "name": "The Dark Forest Hillside"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:03:50.645Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Not done.

Left 2026-11-19: needs a hand-layer edit: putting the secret clearing (space:secret-clearing: 107275 E E S S S and the rest) into the world means turning the space down, and that leaves MAPEDIT.63 item 4's four local lines in its frame stale (108657, 108658, 111069, 111070, spec mapedit63-mirkwood), which counts as lost. The tool cannot take another spec's lines out, and layout_hand.json is not edited by hand in this pack. Plan once the coordinator takes those lines out: secret-clearing state rejected; 108657 at (571,-77) and 108658 at (570,-77) in the world; the two tunnels 111069/111070 a small instance entered south from 108657 (their storey under it). Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still outside. it does fit

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.
