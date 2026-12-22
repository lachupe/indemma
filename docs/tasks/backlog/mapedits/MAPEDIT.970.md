---
id: "MAPEDIT.970"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "15260ea3c950d7f51c439f9e6714b5fb"
requested_at: "2026-11-17T22:16:04Z"
closed: "2026-11-27"
---

# MAPEDIT.970 — this room also has no walls

## Request and captured context

```json
{
  "context": {
    "current_room": "13982",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13982"
  },
  "created_at": "2026-11-17T22:16:04Z",
  "description": "this room also has no walls",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "15260ea3c950d7f51c439f9e6714b5fb",
  "rooms": [
    {
      "authored": {
        "centre": [
          324,
          -212
        ],
        "frame": "space:inside-a-farm-house",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          325,
          -214,
          8.05043506622314
        ]
      },
      "key": "mume:9933464",
      "map_id": "13982",
      "mmapper_cell": [
        324,
        -212,
        0
      ],
      "name": "Inside a Farm House"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:16:09.771Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Related

Likely the same cause as the red flag MAPEDIT.953 (rooms drawn small behind a way-in look that no builder stands, so no walls; fix/outpost-walls-953, package m1118a). Check this room after that lands; if walls are still missing, it is a second cause.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: the farm house room is walled (fixed by 7793f3940 / MAPEDIT.953's fix, landed 11-18). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

## Ground through the floor 2026-11-22 (fix/broken-ground worker; cause found, not fixed)

13982 is a one-room house miniature (space:inside-a-farm-house, 0.438 of a cell: 7 units) set between cells. The bake's level plate for it
(surface.json plates) is far smaller than the room: rim radius 0.98 to 1.98 units against the room's half size of 3.5,
and its centre (-1.0, -0.5) units off the room's middle. The plate is cut from the fine grid's points (2 units apart) that the bake holds
for the room (bake/planes_faces.py round 4b, the core peeled to the room's own points), so a small room set off the
grid keeps one or two points. Outside that blob the land runs on at its own height and rises through the room's floor
inside the walls. The client cannot cut it either: the land mask (GroundRaster.mark_in(), 2 texels a cell) cuts only
texels a room covers whole, and a 7-unit room covers none. Off-grid rounding, bake side: the plate must cover the room's
rectangle (every fine point under it at or under the floor). Needs a bake change and the bake; not built on this branch.
Pictures: arch storage/tmp/proof-walls/r970-*.png.

## Fix 2026-11-22 (branch fix/broken-ground, bake side; proof waits for the landing bake)

The cause above, fixed in the bake: a built room set off the grid holds at its floor every fine point the land inside its
rectangle is drawn from (bake/rect_points.py cover(), planes_region stand areas: its core box grown to the points less than a
point from its rectangle; points another room's core holds stay that room's), so the land is level up to its walls and the
plate (round 4b) covers the room. Offline count on today's bake: 338 built rooms set off the grid get a wider core
(this room among them). Test: tests/test_rect_points.py. Pictures after the landing bake.
