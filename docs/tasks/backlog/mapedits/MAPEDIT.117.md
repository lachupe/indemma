---
id: "MAPEDIT.117"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.117"
owner: "unassigned"
request_id: "339c0e6ca3ec2e08915874b356b35223"
requested_at: "2026-10-25T21:28:25Z"
closed: "2026-11-02"
---

# MAPEDIT.117 — In this area west and north also look as square zig zag lines of water.

## Request and captured context

```json
{
  "context": {
    "current_room": "7515",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7515"
  },
  "created_at": "2026-10-25T21:28:25Z",
  "description": "In this area west and north also look as square zig zag lines of water.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "339c0e6ca3ec2e08915874b356b35223",
  "rooms": [
    {
      "authored": {
        "centre": [
          397.75,
          -62.0
        ],
        "frame": "",
        "size": [
          0.5,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          398.0,
          -62.0,
          3.28295636177063
        ]
      },
      "key": "mume:1794680",
      "map_id": "7515",
      "mmapper_cell": [
        398,
        -62,
        0
      ],
      "name": "The River Bruinen"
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

## Status 2026-10-26 (coordinator, from FIX.296's census)

Not addressed by the closed-sides fix (FIX.296, 2026-10-26): 7515 north and west have no room across; the boundary gives the river's side to the world's land (so rivers are no canals), which draws the square water edges. Left: the edge shape.

## Status 2026-10-26 late (branch claude/blank-sides-water-edges-15d9d5)

Cause: the planes-and-faces tiles (planes_faces.carve_and_fill) make a water room's whole plate water, out to the cell line. Where the land
beside it is lower (7515 west: 12.7-13.2 under a level of 15.10), the water stands over it and its sheet ends on the lattice: the square
zig-zag. Fix in the bake: water_bake.closed_side_banks(), a pass over the final grid in planes_faces_stage.join_tiles(). Along each closed
side of a water room (no exit, no water room, bridge or dock across, not an open side, not the sea's) the water is taken back by a wandering
2-5 units, never off the line's middle or a room's middle disc. The land then rises to about a storey (CLOSED_HEIGHT 4.6, times 0.8-1 by a
noise). It tapers where the river runs on.
Trial (~/mume/storage/tmp/blank-sides/bake/trial-fix against bake/main): 1229 of 1252 closed sides banked, 844 rooms; 3446 water points
taken back, none gained; 32974 points up, 170 down. Water checks are as main's apart from the new counts, OS.sea_faults is clean, and
water_spikes finds 0. Test: tests.test_water_bake.ClosedSideBanks. 7515 west/north have no land under the water beside it.
For the user's look: the banks often draw as soft cliff faces, and at 7013 a storey-high bank stands over the moor plates beside it (a dyke
look from above). NEEDS A RELEASE BAKE (the coordinator's). Captures: /home/db/mume/storage/tmp/blank-sides/{trial-main,trial-fix}.

## Status 2026-10-26 evening (after release 6, branch claude/blank-sides-water-edges-15d9d5)

Merged main (release 6, 1178c66fa). The edge layer (one barrier per edge, FEAT.91 package 11) now builds the water's closed copy:
EdgeLayer.prefers() calls MapPresentation.water_bank_shown(). The coordinator also assigned 8196/8197 and 119088. At 8197 the reach (120.5)
stood on a one-point lip with a 15-unit hollow behind its closed south side (a cliff down, "down 16"). The pass now raises the bank inside
the side and over every point it takes back from the water, however deep the cut bed lay; past the side the drop is still the land's
(CLOSED_DROP_MOST). Before this, those points were left as a trench ten under the bank. Test: tests.test_water_bake.ClosedSideOverADrop.
Trial on arch (~/mume/storage/tmp/blank-sides/bake/r6-fix2 against r6-main, both from release 6's code): 1183 of 1205 closed sides banked;
7625 water points taken back, none gained; 31367 points up (at most 16.9, 8197's cut bed), 75 down (at most 1.7). Water checks are as
main's apart from the new counts, and water_spikes finds 0. 78 raised points stand more than 16 points from the water, all at 12667's closed
north side (the bank's fall-off; rise at most 4).
119088: its own closed south side is banked. 15084's water at 69.4 runs south by its open exit with land a little under it: an open side,
not this rule.
For the user's look (captures ~/mume/storage/tmp/blank-sides/r6-before and r6-after):
- At 7013 the bank draws as a pale, silvery face with straight lines; its face kind may be wrong for a moor.
- At 6983 east and 6982 west the client's rock masses now stand inside or under the new bank. At 6982 west the river's cut-bank record
  (release 6) already makes the side the land's face.
NEEDS A RELEASE BAKE.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
