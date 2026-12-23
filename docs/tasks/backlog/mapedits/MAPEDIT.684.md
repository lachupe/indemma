---
id: "MAPEDIT.684"
kind: "mapedit"
status: "blocked"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "b0b52d215d687e8c4b2f1697d4f54ff9"
requested_at: "2026-11-13T21:24:22Z"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/house-kit-all-1223"
worktree: "mume3d-fornost-walls-1223"
stage_note: "Reserved by House kit (agreed with Mapedits and Stabilize, 2026-12-24); work starts after the cities package has landed"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-fornost-walls-1223", "branch": "feat/house-kit-all-1223", "started": "2026-12-23T23:56:11Z"}
---

# MAPEDIT.684 — we also need a ruined numenor floor, add this to the land and floor tickets

## Request and captured context

```json
{
  "context": {
    "current_room": "5045",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5045"
  },
  "created_at": "2026-11-13T21:24:22Z",
  "description": "we also need a ruined numenor floor, add this to the land and floor tickets",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b0b52d215d687e8c4b2f1697d4f54ff9",
  "rooms": [
    {
      "authored": {
        "centre": [
          265.0,
          -82.0
        ],
        "frame": "space:the-old-castle-s-tower",
        "size": [
          1.0,
          1.0
        ],
        "storey": 2
      },
      "display": {
        "frame": "",
        "position": [
          265.0,
          -82.0,
          2.91286945343018
        ]
      },
      "key": "mume:14768360",
      "map_id": "5045",
      "mmapper_cell": [
        263,
        -82,
        0
      ],
      "name": "In the Tower"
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

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Open, another track: a ruined Numenorean floor is a ground texture (the user: add it to the land and floor tickets). The words of 5045 and 5047 say flagstones and mud; the ground kinds have no ruined-ashlar-paving look, and the paving model rows (`prop:numenorean-paving-slab`, `-broken`) are briefed or requested only. Belongs with FEAT.174 (floor textures) and the ruin kit; no hand data. Visual acceptance: pending.

## Model plan (2026-12-11)

- Thing: `none (a ground texture); related rows prop:numenorean-paving-slab (installed) and prop:numenorean-paving-slab-broken (requested)`
- Classification: NOT-A-MODEL
- Place: map room 5045 In the Tower and 5047 Castle Yard (the Old Castle of the Lone-lands)
- Culture: Dunedain / Numenorean ruin
- Tone: ruined, cracked ashlar, mud, grass
- Existing models checked: ticket body: FEAT.174 floor textures; the ground kinds have no ruined-ashlar paving look
- Verdict: NOT-A-MODEL: a floor texture. For the coordinator: stays open under FEAT.174; the broken slab prop is already a row.
- Not a model request: no row; the ticket stays as it is.

## Status 2026-12-23

Looked into today; it waits on FEAT.174 (covered floors as a ground texture). room_floors.json 5045 and 5046 = broken (applied); a Numenorean make is a texture

## Aligned with House kit 2026-12-24

House kit takes this (board b7f5e1fe8dc4); nobody else starts it.
