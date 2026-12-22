---
id: "MAPEDIT.201"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "c31076b237f4286ad4be77193c237813"
requested_at: "2026-10-31T12:29:14Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:57:33Z"}
---

# MAPEDIT.201 — i don't this this room description suggests redeye style orc-defiled dressing for the room.

## Request and captured context

```json
{
  "context": {
    "current_room": "736",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "736"
  },
  "created_at": "2026-10-31T12:29:14Z",
  "description": "i don't this this room description suggests redeye style orc-defiled dressing for the room.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c31076b237f4286ad4be77193c237813",
  "rooms": [
    {
      "authored": {
        "centre": [
          54.0,
          -45.0
        ],
        "frame": "space:a-steep-staircase",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:a-steep-staircase",
        "position": [
          54.0,
          -45.0,
          -2.0
        ]
      },
      "key": "mume:3588163",
      "map_id": "736",
      "mmapper_cell": [
        53,
        -42,
        0
      ],
      "name": "Cramped Cubicle"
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

A props fix (the room's dressing reads orc-defiled where the words do not say so): open, not geometry.

Triage 2026-11-07 (map-edit coordinator): another track's: props.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: the room's orc-defiled (Redeye) dressing is read from the place's culture and words by the props track; no hand line.
