---
id: "MAPEDIT.458"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ef60e3a5e7b1ed823f19f06a72e51e70"
requested_at: "2026-11-07T01:12:53Z"
closed: "2026-12-18"
---

# MAPEDIT.458 — no exits south !

## Request and captured context

```json
{
  "context": {
    "current_room": "11424",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11424"
  },
  "created_at": "2026-11-07T01:12:53Z",
  "description": "no exits south !",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ef60e3a5e7b1ed823f19f06a72e51e70",
  "rooms": [
    {
      "authored": {
        "centre": [
          238.0,
          -171.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          238.0,
          -171.0,
          0.0645645782351494
        ]
      },
      "key": "mume:6666770",
      "map_id": "11424",
      "mmapper_cell": [
        238,
        -171,
        0
      ],
      "name": "On the Rolling Plains"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): closed side line mapedit458-rolling-plains-south (growth: thick bushes and shrubs) along the south of 11425, 11424, 11423, none of which has a way south. Drawn after the next bake. Undo: drop the line. Visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o458): the south of 11424 is a cut sandstone cliff and a tree line: reads closed. Pictures: ../storage/tmp/walls/before1..3 (arch).

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main: closed side line mapedit458-rolling-plains-south (sides_hand.json, batch mapedit-1107-b) closes the south of 11425, 11424, 11423; no new edit.
Capture rooms: 11424 11425 11423

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: already on main per sides_hand mapedit458-rolling-plains-south; pictures to confirm

## Needs verification 2026-12-11 (mapedit close pass)

Room 11424 On the Rolling Plains, south side: a hand side line (data/overlays/sides_hand.json, mapedit458-rolling-plains-south) is on main; the walls look of 2026-11-22 read closed. Take a picture of 11424 looking south.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you look at room 11424 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

The user's words (status board answer 4d5c98c9e620, 2026-12-17 23:06):

> its ok, close
