---
id: "MAPEDIT.642"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "f2db2fdca4cd8f281f01f3f3d0e6ec5a"
requested_at: "2026-11-13T20:24:34Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:22Z"}
---

# MAPEDIT.642 — this room is actually a cavern. Description suggest it might be placed for example 1 east or 1 north

## Request and captured context

```json
{
  "context": {
    "current_room": "117954",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117954"
  },
  "created_at": "2026-11-13T20:24:34Z",
  "description": "this room is actually a cavern. Description suggest it might be placed for example 1 east or 1 north of the parent room and presented as an exit down.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f2db2fdca4cd8f281f01f3f3d0e6ec5a",
  "rooms": [
    {
      "authored": {
        "centre": [
          237.0,
          -51.0
        ],
        "frame": "space:wide-cavern",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:wide-cavern",
        "position": [
          237.0,
          -51.0,
          0.0
        ]
      },
      "key": "mume:7183777",
      "map_id": "117954",
      "mmapper_cell": [
        237,
        -51,
        0
      ],
      "name": "Wide Cavern"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

The Wide Cavern 117954 is a cave instance entered by the way down from Cedar Brake 117952, its mouth in the free cell east of the brake (231,-61; half a cell a side, facing the brake), where the grid has the cavern, instead of a stair miniature under the brake. Undo: drop the space entry space:wide-cavern from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> North is still fully accessable. Get fable adviser to study the situation with the exits.

## Worker me1115b 2026-11-15 (branch mapedit/me1115b)

Not mine: the user's complaint is that the exit north is still fully accessible (open side/door, waits for the door worker and m1115j). Left in fixing.

Capture rooms: 117954

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261114_fornost_road.json
