---
id: "MAPEDIT.881"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "54df6cfade8cbaea61e4a6af790274e1"
requested_at: "2026-11-16T21:12:56Z"
closed: "2026-11-27"
---

# MAPEDIT.881 — mgoto into this room drops you almost off the east cliff. It has strange off-the center alignment

## Request and captured context

```json
{
  "context": {
    "current_room": "2736",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2736"
  },
  "created_at": "2026-11-16T21:12:56Z",
  "description": "mgoto into this room drops you almost off the east cliff. It has strange off-the center alignment",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "54df6cfade8cbaea61e4a6af790274e1",
  "rooms": [
    {
      "authored": {
        "centre": [
          189.5,
          -69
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
          189,
          -69,
          2.33186149597168
        ]
      },
      "key": "fp:2e41276de983",
      "map_id": "2736",
      "mmapper_cell": [
        197,
        -69,
        0
      ],
      "name": "Edge of the Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:13:02.082Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): NOT FIXED, taken back. The batch widened Edge of the Valley 2736 to 1.25 and squeezed Grassy Field 2715 to 0.25 of a cell; package m1117e's release verify failed on it ("paint.bin: the plates' centres painted as their floors ... ['2715']": a quarter-cell plate has no floor at its centre), and it undid the user's own layout of MAPEDIT.850 (2715 half a cell, 2736 a full room). The 850 lines are back as on main and the spec mapedit_1116_valley_edge.json is removed. Cause still open: 2736 stands at [189.5,-69] 1x1, so mgoto lands at its middle, half a cell from its east side; why it reads as "almost off the east cliff" and "off-the-center" needs a picture of the room's ground and cliff (heights HS.677/HS.678 and the readings' east cliff) once pictures are allowed again.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): read, not edited. As the 2026-11-17 line says: 2736 stands at [189.5,-69] 1x1 and mgoto lands at its middle; the widen/squeeze tried then broke the release verify and the user's MAPEDIT.850 layout. Left 2026-11-19: needs a picture of the room's ground and its east cliff (HS.677/HS.678) to see why it reads off-centre; no hand line can be chosen without it. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still the same

## Fix 2026-11-22 (branch fix/broken-ground, hand-over; the user's look pending)

Cause: RoomGround.plate_of() measured the bake's plate centre from the room's integer cell, not from the room's middle
(its rectangle's centre). 2736 stands at [189.5, -69] (MAPEDIT.850's layout), so its plate read 7 units east of where the bake
laid it, and the stand spot was clipped to the east edge: mgoto put the body at (6.3, -0.9) on the cliff face, 4.4 under the
room's floor. 573 rooms put between cells (hand layouts, miniatures) had the same offset. Fix: the plate is read from the bake's
`middle` (else MapLayout.centre_of()); 2736's stand spot is now (-0.5, 0.5) on top, at the room's floor 10.73.

Probe: `tools/arrival_spots_probe.gd --rooms=2736` (every way in: feet on the drawn ground, no solid crossed); test
`tests/arrival_spots_smoke.gd` (fast). Pictures before/after (off screen, arch): `storage/tmp/brokenground/before/a2736.png`,
`storage/tmp/brokenground/a5/b2736.png`. Code only, no data: undo is reverting the branch.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 2736: long brown bars float across the room (one across the south of the close view, several over the tree ring in play-east); the player's place against the east cliff cannot be judged past them.

Look at: 2736-close, 2736-play-east

Pictures:
- <storage>/tmp/shots-ef78-b3/MAPEDIT.881/2736-play-east.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.881/2736-side-east.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.881/2736-overview.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.881/2736-close.png

## Fix 2026-11-22 (branch fix/visual-3, hand-over; the user's look pending)

The bars were not near 2733's floor: they are the canopy limbs (SideDraw `Side_limb`, bake/side_canopy.py) of the tree rooms 2734 and
2735, stacked up the tree over 2733 (platforms 12.4 and 17.0), a limb along each side of their half cell (x 2600-2608) at platform + 2,
16 and 8 long, beside 2736's west side (found with an off-screen census of the MultiMesh instances; headless runs give no instance
transforms). Their crowns go through Palette.foliage() and are left out between the camera and the figure's room; the limbs were drawn in
the plain material and stayed there bare, across the room. Fix: the canopy's pieces (SideDraw.CANOPY_PIECES: crown, limb) share the
leaves' material (canopy_material()); tests/foliage_clear_rules_smoke.gd holds every canopy piece to it. Runtime only, no bake.
Left: outside the left-out circle the limbs still show along the tree's sides among its leaves (2736-close: two limbs west of the room).
