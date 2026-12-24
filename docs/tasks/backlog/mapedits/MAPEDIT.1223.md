---
id: "MAPEDIT.1223"
kind: "mapedit"
status: "blocked"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "f2e23c31e4e140ddee0127f33685637d"
requested_at: "2026-11-25T23:44:18Z"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "dc6f0fce-9fce-4758-b8dc-f789a6d93c33", "mapedit-1223"]
stage: "in-progress"
branch: "feat/rivendell-homes-1444-1223"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24: 'assign them to yourself'); not started unless a branch is named"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "feat/rivendell-homes-1444-1223", "started": "2026-12-24T21:47:54Z"}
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

## Session 2026-12-23

City kit: already gone, proven in the bake of 2026-12-23 12:31 (120206 wall_look timber, kit empty; from the hand line of mapedit-20261221-models-ui; FIX.1370 changes nothing here, 11404 is timber too). Better inner kits: still needs the model module:barn-wall-timber-interior; the barn draws the shared timber wall pieces. No code or data change, branch claude/mapedit-1223-540c3e @ 240a21927b. Not checked on a picture. Views: barn:120206:orbit:30:0.5:20, barn-in:120206:eyes:90

## Status 2026-12-23

Looked into today; it waits on a model: a timber inside wall for barns.

## 2026-12-24 House kit

Answer to Mapedits: the barn's inside walls (120206, 11404) are built from the house kit (timber boards and posts), no paid model. House kit takes it after FEAT.748.

## Model question 2026-12-24

The user, asked about a new model here: "Align with house kit session". Not ordered; the question is with House kit (board, 2026-12-24).

## House kit 2026-12-24

House kit builds timber inside walls from the kit after Rivendell; no model.
