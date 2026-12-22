---
id: "MAPEDIT.934"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d6298b10da5f799aa43ba0c2cf29964e"
requested_at: "2026-11-17T15:00:28Z"
superseded_by: "FIX.795"
closed: "2026-12-12"
---

# MAPEDIT.934 — when coming down from above, the char lands exactly IN the tree

## Request and captured context

```json
{
  "context": {
    "current_room": "2733",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2733"
  },
  "created_at": "2026-11-17T15:00:28Z",
  "description": "when coming down from above, the char lands exactly IN the tree",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d6298b10da5f799aa43ba0c2cf29964e",
  "rooms": [
    {
      "authored": {
        "centre": [
          188.75,
          -69
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          189,
          -69,
          1.7017662525177
        ]
      },
      "key": "fp:e842539a5ca4",
      "map_id": "2733",
      "mmapper_cell": [
        196,
        -69,
        0
      ],
      "name": "A Beautiful Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T15:00:34.014Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Fix 2026-11-22 (branch fix/broken-ground, hand-over; the user's look pending)

Cause: two. (1) The plate offset of MAPEDIT.881 (2733 stands at [188.75, -69], half a cell wide): its stand spot sat on
its west edge. (2) Coming down the climb, the body was walked from the way's mouth toward the room's MIDDLE and stopped at it at
most; the climb (Way/Timber, the tree) stands at the middle of a plate of radius 1, so the body stopped inside the tree. Fix:
it walks toward the room's stand spot and is then held on the plate and off the floor its ways take (RoomArea.walked_in());
RoomLayout.clear_of_ways() takes the nearest clear point of the room where the plate is too small to hold one clear of its way.
Arriving from up and from the east now ends at (0.26, -0.63), clear of the trunk (before: (0, 0), inside it).

Probe: `tools/arrival_spots_probe.gd --rooms=2733` (every way in: feet on the drawn ground, no solid crossed); test
`tests/arrival_spots_smoke.gd` (fast). Pictures before/after (off screen, arch): `storage/tmp/brokenground/before/a2733.png`,
`storage/tmp/brokenground/a5/b2733.png`. Code only, no data: undo is reverting the branch.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Coming down into 2733 the player still stands pressed against a tree trunk (a cut trunk of the player's height, touching), under a log beam and the tree canopy.

Look at: 2733-close, the player and the trunk

Pictures:
- <storage>/tmp/shots-ef78-b4/MAPEDIT.934/2733-play-north.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.934/2733-play-south.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.934/2733-up.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.934/2733-down.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.934/2733-overview.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.934/2733-close.png

## Re-check 2026-11-22 (fix/ground-2 worker; cause found, not fixed)

Still pressed against the trunk: 2733 is drawn at 0.707 (a small room) and its way up (a tree, anchor at [1.41, 1.41], facing 270)
is drawn about 1.7 units off its anchor (Ground/Ascent/Pieces/Way/Timber spans x -1.51..0.75, z -0.40..0.75 in the room's frame),
while the stand spot is kept clear of the anchor's footprint (RoomLayout.clear_of_ways()): the spot (0.26, -0.63) lies inside the
drawn trunk. The way pieces' placement in a scaled room and the anchor disagree (RoomWaysBuilder / RoomGroundFrame); needs its own fix.

## Fix 2026-11-22 (branch fix/ground-3, hand-over; the user's look pending)

Cause traced: in a room drawn squeezed (2733: half a cell wide, drawn at 0.707) LocalSpaceRoot.unstretch_by() turns the way's frame
("Pieces", at minus the way's pivot) back to its own shape (scale 0.707, 0.707, 1.414) about its own origin, so the way ("Way", at plus
the pivot inside it) moved off its anchor: the tree stood 2.5 units off its place and the stand spot, kept clear of the anchor, lay in
the drawn trunk. Fix: a way's frame turns back about its way's pivot. Walk-ins also keep off the ways' floor wherever they land
(RoomArea.walked_in(); the plate only where the land drops). Probe: 2733 from up and mgoto stand clear of the trunk; pictures (arch):
storage/tmp/brokenground/g3c/a2733.png, c2733.png (the climbing trunk at its arrow). Left: the long brown bars over 2733 and 2736 are
the branches of the room's big tree prop, not the way. Runtime only.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The stand spot is now clear of the climbing trunk, but the room is still framed by straight smooth untextured beams (the tree prop's branches) in a square, one passing right over the player; it reads as scaffolding, not a tree.

Look at: 2733-close, 2733-down

Pictures:
- <storage>/tmp/shots-4b17-b4/MAPEDIT.934/2733-play-north.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.934/2733-play-south.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.934/2733-up.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.934/2733-down.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.934/2733-overview.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.934/2733-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/ground-3 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-11 by FIX.795

The way up or down in room 2733 (arrival lands in the tree) is a case FIX.795 lists (landed 2026-12-10, one record per way decided once in the bake). Recheck this room in FIX.795's shots; reopen with that evidence if it still fails. Closed 2026-12-11 in the MAPEDIT close pass: duplicate of FIX.795.
