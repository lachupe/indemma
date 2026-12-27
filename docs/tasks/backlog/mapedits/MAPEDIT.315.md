---
id: "MAPEDIT.315"
kind: "mapedit"
status: "blocked"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "18e596f5ddd1961e72464303264f2212"
requested_at: "2026-11-01T00:06:31Z"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "in-progress"
branch: "mapedit/315-1227"
worktree: "mume3d-mapedit-315-1227"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-mapedit-315-1227", "branch": "mapedit/315-1227", "started": "2026-12-27T22:25:17Z"}
---

# MAPEDIT.315 — this room seems to have LOTS of history and tapestries

## Request and captured context

```json
{
  "context": {
    "current_room": "17988",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17988"
  },
  "created_at": "2026-11-01T00:06:31Z",
  "description": "this room seems to have LOTS of history and tapestries",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "18e596f5ddd1961e72464303264f2212",
  "rooms": [
    {
      "authored": {
        "centre": [
          257.0,
          -83.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          257.0,
          -83.0,
          0.0369565486907959
        ]
      },
      "key": "fp:7dd914a9b2dd",
      "map_id": "17988",
      "mmapper_cell": [
        258,
        -83,
        0
      ],
      "name": "The Great Weavehall"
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

Not geometry: routed to FEAT.17 (murals and tapestries the words name). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.17.

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open (code, not hand data). The user: "this room seems to have LOTS of history and tapestries" (The Great Weavehall 17988). FEAT.17 landed 2026-10-21, before this request, and kept tapestries as banners (FIX.119); the room's own reading (data/special_places.json: walls "tapestries", "a dozen woven tapestries") is drawn by nothing that hangs cloth on a room's walls (room_doors.gd hangs cloth only in a way). Wants a rule for wall hangings from the words; the special places track (FEAT.29, parked) owns it.

## Model plan (2026-12-11)

- Thing: `prop:wall-tapestry-woven`
- Classification: NEW
- Place: map room 17988 The Great Weavehall (the Old East Road), a dozen woven pictures along the north wall; about 104 rooms name tapestries
- Culture: Dunedain / Numenorean descent (Radorac's hall, Old East Road)
- Tone: old, rich, faded dyes, dusty, memory
- Existing models checked: assets.py find tapestry, banner, wall hanging, mural: only demon dungeon banners and flat murals (mural_arnor-kings, mural_arnor-battle); FEAT.17 kept banners; no wall-hanging rule
- Verdict: No hanging-cloth piece. New row written; the rule that hangs cloth from a room's words belongs to the special-places track (FEAT.29, parked).
- Importance: P2

Waits on model: prop:wall-tapestry-woven

## Status 2026-12-23

Looked into today; it waits on a model: a woven wall tapestry (hanging rule FEAT.29). five hand murals on the north wall (17988:north); no hanging cloth piece; guard none

## Tried 2026-12-27

Not landed, on purpose: mapedit/315-1227 @ 2711a938ef hung five installed cloths (town_withered_tapestry, town_blue_tapestry) in place of the five painted history scenes. They are plain and ragged cloths without a scene, so the hall would show less history than now; the review held it too. Still needed: a woven cloth that shows a scene (prop:wall-tapestry-woven). A dozen fit the 16 m north wall only when narrower than 1.2 m or in two rows. Room text: they show the history of the grandson of Radorac (Numenor's last days, the Armada, Tuna, the Caves of the Forgotten).
