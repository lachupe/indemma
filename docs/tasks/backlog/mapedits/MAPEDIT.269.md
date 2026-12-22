---
id: "MAPEDIT.269"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "870a876226b18c60f91d63b727f46abf"
requested_at: "2026-10-31T23:22:14Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:57:49Z"}
---

# MAPEDIT.269 — column should stand a bit to the sides, to let fps or fighting happen

## Request and captured context

```json
{
  "context": {
    "current_room": "2088",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2088"
  },
  "created_at": "2026-10-31T23:22:14Z",
  "description": "column should stand a bit to the sides, to let fps or fighting happen",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "870a876226b18c60f91d63b727f46abf",
  "rooms": [
    {
      "authored": {
        "centre": [
          107.0,
          -91.0
        ],
        "frame": "space:black-forest",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:black-forest",
        "position": [
          107.0,
          -91.0,
          0.0
        ]
      },
      "key": "fp:c945f19ad2bf",
      "map_id": "2088",
      "mmapper_cell": [
        111,
        -94,
        0
      ],
      "name": "The Underground Garden"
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

## Batch 2026-11-01

Not geometry: routed to a prop placement note: columns aside so fights have room (FEAT.61-style props review). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.61-style props.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: columns kept to the sides so a fight has room is a props placement rule (FEAT.61-style props review); no hand line.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 2088 "The Underground Garden" (the Road to Grey Havens, CAVERN): a circular room with big pillars and an empty fountain in the centre.
- Routed 2026-11-01 as a props placement note, FEAT.61-style; FEAT.61 itself is the dwarven props list (done) and is not this. No current rule or ADR says where columns stand (docs/decisions/current-project-decisions.md, docs/adr/INDEX.md checked).
- Reply: the pillars stand where the prop rule or a hand put them; a clear centre for fights is not a rule yet.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1389 (The place words of another noun put the pillars in the middle of the room).
