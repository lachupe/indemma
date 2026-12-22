---
id: "MAPEDIT.1117"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0d9e244cadad2b131fd9effebb1616cd"
requested_at: "2026-11-20T00:19:33Z"
closed: "2026-11-27"
---

# MAPEDIT.1117 — floor is broken!

## Request and captured context

```json
{
  "context": {
    "current_room": "12216",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12216"
  },
  "created_at": "2026-11-20T00:19:33Z",
  "description": "floor is broken!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0d9e244cadad2b131fd9effebb1616cd",
  "rooms": [
    {
      "authored": {
        "centre": [
          274,
          -168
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
          274,
          -168,
          0.531377375125885
        ]
      },
      "key": "mume:10299570",
      "map_id": "12216",
      "mmapper_cell": [
        274,
        -168,
        0
      ],
      "name": "Heath-covered Land"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:19:39.173Z"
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

Off-screen picture (`storage/tmp/brokenground/a5/f12216.png`): the floor is not missing: the room's cell is drawn as a flat
dark blue-grey square with hard straight edges under the grass. Not FIX.596's ground/heights cause: the plate, paint
(paint.bin, paint_classes.bin) and cover record (cover.json: heath/gravel, patch none) are ordinary and the room has no water.
The same look in 1121 (117432) and 1131 (104782): one shared cause in the land's drawing, not traced. Needs its own FIX.

## Fix 2026-11-22 (branch fix/broken-ground, hand-over; the user's look pending)

Cause: an entrance set between two rooms of the world (a portal piece on the line between two cells) has a footprint the land
owns (GroundEdges.land_owns_foot(): the land draws its cells, the rooms there too), so GroundDiscovery.foot_rule() cuts nothing
for it; but GroundTextures.update_detail() marked every cell of a hidden space in the detail mask regardless, and the land's
shader gave way there (built_in_detail()), with nothing else drawing a floor: the sky showed as a flat dark square. 13 such
footprints, 26 cells on adra (space:ruins-under-the-bluff over 12216, space:farm-track over 117432, space:hidden-path-2 over 104782, space:lorien, space:the-troll-caves, ...). Fix: update_detail() skips a footprint the land owns. Test: horizon_smoke
check_owned_footprint_no_hole() (every such footprint, seen from each room of its cells; red without the fix at
space:the-troll-caves). Pictures (off screen, arch): before `storage/tmp/brokenground/a5/f12216.png`, after
`storage/tmp/brokenground/dark2/e12216.png` (12216 draws its ground whole). Runtime only, no bake.
