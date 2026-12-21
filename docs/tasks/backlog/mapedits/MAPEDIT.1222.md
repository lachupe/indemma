---
id: "MAPEDIT.1222"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "8eaaa6794ed2ac8d0fa40edf938fed9c"
requested_at: "2026-11-25T23:37:52Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:16Z"}
---

# MAPEDIT.1222 — we got to replace this bedrolls with better models

## Request and captured context

```json
{
  "context": {
    "current_room": "109647",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109647"
  },
  "created_at": "2026-11-25T23:37:52Z",
  "description": "we got to replace this bedrolls with better models",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "8eaaa6794ed2ac8d0fa40edf938fed9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          355,
          -24
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          355,
          -24,
          0
        ]
      },
      "key": "mume:3073074",
      "map_id": "109647",
      "mmapper_cell": [
        355,
        -24,
        0
      ],
      "name": "Stark Dwelling"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:37:57.725Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Model plan (2026-12-11)

- Thing: `prop:troll-sleeping-pile (installed 2026-12-01, a troll sleeping pile of straw, leaves and matted furs)`
- Classification: READY
- Place: map room 109647 Stark Dwelling (the Trollshaws), three tall piles of grass, leaves and animal furs
- Culture: trollish / primitive cave-dwellers (the Trollshaws)
- Tone: stark, bare, rough, grim
- Existing models checked: assets.py find sleeping, bed, fur: troll-sleeping-pile (109530 "crude sleeping piles of straw and fur"), orc_pallet, next_hut_sleeping_bed_furs; today bedroll.glb (nature kit survival pack) is drawn
- Verdict: READY: place the troll sleeping pile instead of the survival bedroll, three times; no new model.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.
