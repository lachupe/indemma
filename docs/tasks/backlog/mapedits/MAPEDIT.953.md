---
id: "MAPEDIT.953"
kind: "mapedit"
status: "done"
priority: "P0"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f1a2c3538a1126a524a48c4968c48e60"
requested_at: "2026-11-17T21:23:34Z"
closed: "2026-11-27"
---

# MAPEDIT.953 — Erm, walls are totally missing. RED FLAG. Research this! there is only one exit, but walls are missi

## Request and captured context

```json
{
  "context": {
    "current_room": "97493",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97493"
  },
  "created_at": "2026-11-17T21:23:34Z",
  "description": "Erm, walls are totally missing. RED FLAG. Research this! there is only one exit, but walls are missing. From the outside this is a flying roof",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f1a2c3538a1126a524a48c4968c48e60",
  "rooms": [
    {
      "authored": {
        "centre": [
          249,
          -178
        ],
        "frame": "space:outpost",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          251,
          -177,
          0.899956524372101
        ]
      },
      "key": "mume:4028412",
      "map_id": "97493",
      "mmapper_cell": [
        249,
        -178,
        -1
      ],
      "name": "Outpost"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:23:39.799Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Routing 2026-11-17

The user's red flag: P0, assigned by the laptop coordinator to the green-banks-546 session (side builder context from
FIX.546), to research why a one-exit building (Outpost 97493) is drawn with no walls ("a flying roof") and fix it at the
source.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: the Outpost 97493 has its walls (o953, x953w from the west); a dark band between the wall tops (about 2 units) and the roof remains: the roof stands higher than the dungeon-kit walls. Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

## Ground through the floor 2026-11-22 (fix/broken-ground worker; cause found, not fixed)

97493 is a one-room house miniature (space:outpost, 0.438 of a cell: 7 units) set between cells. The bake's level plate for it
(surface.json plates) is far smaller than the room: rim radius 0.98 to 1.98 units against the room's half size of 3.5,
and its centre (0, -0.5) units off the room's middle. The plate is cut from the fine grid's points (2 units apart) that the bake holds
for the room (bake/planes_faces.py round 4b, the core peeled to the room's own points), so a small room set off the
grid keeps one or two points. Outside that blob the land runs on at its own height and rises through the room's floor
inside the walls. The client cannot cut it either: the land mask (GroundRaster.mark_in(), 2 texels a cell) cuts only
texels a room covers whole, and a 7-unit room covers none. Off-grid rounding, bake side: the plate must cover the room's
rectangle (every fine point under it at or under the floor). Needs a bake change and the bake; not built on this branch.
Pictures: arch storage/tmp/proof-walls/r953-*.png.

## Fix 2026-11-22 (branch fix/broken-ground, bake side; proof waits for the landing bake)

The cause above, fixed in the bake: a built room set off the grid holds at its floor every fine point the land inside its
rectangle is drawn from (bake/rect_points.py cover(), planes_region stand areas: its core box grown to the points less than a
point from its rectangle; points another room's core holds stay that room's), so the land is level up to its walls and the
plate (round 4b) covers the room. Offline count on today's bake: 338 built rooms set off the grid get a wider core
(this room among them). Test: tests/test_rect_points.py. Pictures after the landing bake.

## Census 2026-11-22 (FIX.616, branch fix/building-walls)

The research the red flag asked for, map-wide: tools/place_walls_census.py --buildings on main 4b17906d8's bake counts every building
room's sides with no exit (6975 sides, 2684 rooms, every frame and the land). Roofed buildings are walled everywhere but 4 sides (eased
ground, fixed in FIX.616) and 4 held for a way-in model. The class left was buildings under the open sky (ruins, roofless or sun-flagged
huts and stables: 22 rooms, 61 sides with rocks and thickets for walls): walled by FIX.616 after its landing bake. This room itself shows
its walls on main (see the look above).
