---
id: "MAPEDIT.1131"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a422d18b3f2fa1861706ff7be34cbd98"
requested_at: "2026-11-20T00:56:35Z"
closed: "2026-11-27"
---

# MAPEDIT.1131 — floor is broken

## Request and captured context

```json
{
  "context": {
    "current_room": "104782",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104782"
  },
  "created_at": "2026-11-20T00:56:35Z",
  "description": "floor is broken",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a422d18b3f2fa1861706ff7be34cbd98",
  "rooms": [
    {
      "authored": {
        "centre": [
          511,
          -79
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          511,
          -79,
          2.11786675453186
        ]
      },
      "key": "mume:4284898",
      "map_id": "104782",
      "mmapper_cell": [
        511,
        -79,
        0
      ],
      "name": "Tangled Bushes"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:56:50.214Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): the floor is broken (ground defects): the class is FIX.596; fixed with it.

## Re-check 2026-11-22 (fix/broken-ground worker, current main 52f6d13ec)

Off-screen picture (`storage/tmp/brokenground/a5/f104782.png`): the same flat dark square as MAPEDIT.1117 (see there); not
FIX.596's cause. Needs its own FIX.

## Fix 2026-11-22 (branch fix/broken-ground, hand-over; the user's look pending)

Cause: an entrance set between two rooms of the world (a portal piece on the line between two cells) has a footprint the land
owns (GroundEdges.land_owns_foot(): the land draws its cells, the rooms there too), so GroundDiscovery.foot_rule() cuts nothing
for it; but GroundTextures.update_detail() marked every cell of a hidden space in the detail mask regardless, and the land's
shader gave way there (built_in_detail()), with nothing else drawing a floor: the sky showed as a flat dark square. 13 such
footprints, 26 cells on adra (space:ruins-under-the-bluff over 12216, space:farm-track over 117432, space:hidden-path-2 over 104782, space:lorien, space:the-troll-caves, ...). Fix: update_detail() skips a footprint the land owns. Test: horizon_smoke
check_owned_footprint_no_hole() (every such footprint, seen from each room of its cells; red without the fix at
space:the-troll-caves). Pictures (off screen, arch): before `storage/tmp/brokenground/a5/f104782.png`, after
`storage/tmp/brokenground/dark2/e104782.png` (104782 draws its ground whole). Runtime only, no bake.
