---
id: "MAPEDIT.1223"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "f2e23c31e4e140ddee0127f33685637d"
requested_at: "2026-11-25T23:44:18Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:58:59Z"}
---

# MAPEDIT.1223 — this is a barn, not a city. We need better inner kits

## Request and captured context

```json
{
  "context": {
    "current_room": "120206",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120206"
  },
  "created_at": "2026-11-25T23:44:18Z",
  "description": "this is a barn, not a city. We need better inner kits",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "f2e23c31e4e140ddee0127f33685637d",
  "rooms": [
    {
      "authored": {
        "centre": [
          395,
          -80
        ],
        "frame": "space:house-120206",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:house-120206",
        "position": [
          395,
          -80,
          0
        ]
      },
      "key": "mume:15894075",
      "map_id": "120206",
      "mmapper_cell": [
        395,
        -80,
        0
      ],
      "name": "Old Barn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:44:24.202Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/batch3-1130, the Trollshaws and the Ettenmoors rim): asks for better inner kits for a barn (space:house-120206 draws Barn.glb as an instance): the inside kit is code or models. Left open.

## Model plan (2026-12-11)

- Thing: `module:barn-wall-timber-interior`
- Classification: NEW
- Place: map room 120206 Old Barn (the Ettenmoors, space:house-120206); other barn insides (Inside the Barn 11404)
- Culture: Men of the North / Eriador farm timber (neutral for any Mannish barn)
- Tone: worn, dusty, abandoned, muted
- Existing models checked: assets.py find barn, timber, plank: only outsides (barn-intact-mannish, farm-frontage-barn-stable requested) and stone ruin walls; the inside is drawn with the city kit
- Verdict: No inner timber wall for a barn exists. New wall-module row written; the room-kind rule that picks it is code (FIX.797 / room kinds).
- Importance: P2

Waits on model: module:barn-wall-timber-interior

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1370 (Barns and the insides of trees are drawn with the town's stone kit).
