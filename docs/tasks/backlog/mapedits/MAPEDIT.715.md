---
id: "MAPEDIT.715"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "c186e84e4f2198ac48eaac7f3f7536d9"
requested_at: "2026-11-14T10:18:32Z"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "849e01b1-de1d-4347-9b67-c973a29c7fbd", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "House kit", "Mapedits", "mapedit-714"]
stage: "in-progress"
branch: "feat/house-kit-all-1223"
worktree: "mume3d-fornost-walls-1223"
stage_note: "Reserved by House kit (agreed with Mapedits and Stabilize, 2026-12-24); work starts after the cities package has landed"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-fornost-walls-1223", "branch": "feat/house-kit-all-1223", "started": "2026-12-23T23:56:20Z"}
---

# MAPEDIT.715 — this room should be this battlement when we finish battlements

## Request and captured context

```json
{
  "context": {
    "current_room": "17860",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17860"
  },
  "created_at": "2026-11-14T10:18:32Z",
  "description": "this room should be this battlement when we finish battlements",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c186e84e4f2198ac48eaac7f3f7536d9",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -13
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 3
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          216,
          -13,
          3
        ]
      },
      "key": "fp:d598f124bb36",
      "map_id": "17860",
      "mmapper_cell": [
        218,
        -17,
        0
      ],
      "name": "Tower at the Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T10:18:33.090Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Diagnosis 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114)

Needs a model and a room kind, not hand data; the user's words are "when we finish battlements". Tower at the Gate 17860 (the tower's top, storey 3: "A brightly-coloured banner hangs from the ramparts") has the same cause as MAPEDIT.714 and MAPEDIT.619: the ruined/crenellated battlement module (`module:numenorean-battlement-ruined`, docs/model-requests.md, requested, none yet) and a room kind that places it along a tower top's closed sides. Left open.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: fcee58187 (2026-11-14) names it; branch mapedit/batch-mreq-1114 gone; nothing reopened it (ticket cleanup 2026-12-01)
- the branch field was: mapedit/batch-mreq-1114

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.322 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Cause (proven from data/world/edges.json.gz): 17856 and 17860 have four closed Dunedain sides, unroofed, each one plain 1.6 parapet course; bake/side_pieces/battlements.py (FEAT.322 first slice) read only the room name, and 'Tower at the Gate' names no battlement. Changed: the rule also takes words saying 'you lean on the battlement' (FEAT.322's own 'lean on'; matches 17856 and 17860 only in data/map/rooms). Expected (read in code, not baked): the closed sides take the merlon run low_walls/parapet-mannish at 1.7, or the knee-high kerb on a side over a lower open yard. Still missing: the corbelled crown and corner piers (models installed, unused; FEAT.322 tower-top kind). Branch claude/mapedit-714-c7fc0c @ a94b987b81, no Fixes trailer. Views: tower-a:17856:orbit:0:0.6:18 tower-b:17860:orbit:0:0.6:18

## Aligned with House kit 2026-12-24

House kit takes this (board b7f5e1fe8dc4); nobody else starts it.

## Closing review 2026-12-25

Held. Same as MAPEDIT.714 (room 17860, same code and picture): needs the Numenorean battlement placed and a picture of 17860.

## 29 December: new battlement

The tower top wears house_parts/old_stone/battlement-ruined, about 1.33 m above the floor, all four closed sides; exits and 17857 unchanged. fix/fornost-tower-tops-1229 @ fb6fe5a765, merged into integration/house-kit-bake-1229a. Waits for the bake and a look.
