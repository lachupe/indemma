---
id: "MAPEDIT.315"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "18e596f5ddd1961e72464303264f2212"
requested_at: "2026-11-01T00:06:31Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:58:57Z"}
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
