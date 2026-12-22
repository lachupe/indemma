---
id: "MAPEDIT.750"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6d02bd7463dc00c672a3f690cd3bc490"
requested_at: "2026-11-14T16:20:30Z"
closed: "2026-12-12"
---

# MAPEDIT.750 — exits N W S are not blocked

## Request and captured context

```json
{
  "context": {
    "current_room": "5443",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5443"
  },
  "created_at": "2026-11-14T16:20:30Z",
  "description": "exits N W S are not blocked",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6d02bd7463dc00c672a3f690cd3bc490",
  "rooms": [
    {
      "authored": {
        "centre": [
          290,
          -87
        ],
        "frame": "space:the-stoor-village",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-stoor-village",
        "position": [
          290,
          -87,
          0
        ]
      },
      "key": "fp:183a62651905",
      "map_id": "5443",
      "mmapper_cell": [
        290,
        -87,
        0
      ],
      "name": "A Small River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:20:36.454Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/sides_hand.json line stoor-river-gorge (cliff): the closed sides of the Stoor village river rooms: 5444 south and west, 5445 west, north and east, 5441 north, 5442 east and south, 5443 north, west and south ("the mighty canyon walls", "a gorge sixty feet deep. The cliffs rise sheerly"). Shows after the bake. Undo: drop the line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> W and S blocked, N is not

## Fix 2026-11-22 (branch fix/miniature-walls, walls worker)

Cause: the hand line stoor-river-gorge (sides_hand.json) names rooms of space:the-stoor-village, a frame, and the frames' sides read no hand line (the land's pass only), so the 2026-11-19 line was never laid. Fix: frames read the hand lines (bake/side_frames.py). Caveat, seen on the picture o750 (2026-11-22): 5443 north / 5444 south is water on both sides (one pond); a cliff kind's foot rocks do not stand in water (T9), so that one side may still read open after the bake: water to water with no exit is a design question (a closed side across open water draws nothing, side_water.wet_spans()).
Pictures before: ../storage/tmp/walls (arch)/before1, before2. NEEDS THE LANDING BAKE (sides); not seen after.

## Water sides 2026-11-22 (walls worker)

The user, 2026-11-22, on closed sides across open water: "If i requested the rooms to connect, then leave this connection as is - i asked for several rivers to flow under the bridges, where the room was missing." No class rule: water to water stays open unless a ticket asks for a barrier there.
This ticket asks for the barrier (N W S not blocked). W and S: the stoor-river-gorge line now applies in the village's frame (fix/miniature-walls). N (5443 north / 5444 south, one pond on both sides): a hand line alone draws nothing there: the bake keeps every rock, wall and bush out of water (side_water.out_of_water(), checked as T9; only reeds and a ford's stones may stand in it), so the line's cliff lays no piece on that edge. A barrier in the water needs the bake to let a hand line's pieces stand in water (rocks of a gorge's rapids, tall enough over the water); proposed as a follow-up, not done here. Stays open.

## Walls worker round 3, 2026-11-22

Fix on fix/miniature-walls: a hand side line's river rocks may stand in water (kind rapids, bake/side_water.py HAND_WET_KINDS: only from sides_hand.json, T9 holds for every other piece), grown over the water's sheet; line stoor-river-rapids on 5443 north / 5444 south from 5443's words "Rocks jut up from the bottom of the river bed" (taken out of stoor-river-gorge). Test: test_side_pieces HandRapids. Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> North of 5443 is still only the low pebble border on the bank with open grass beyond; the rock line across the water has gaps.

Look at: 5443-play-north, 5443-close

Pictures:
- <storage>/tmp/shots-ef78-b3/MAPEDIT.750/5443-play-north.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.750/5443-play-south.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.750/5443-overview.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.750/5443-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

As MAPEDIT.745 (the same edge, 5443 north / 5444 south). Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> N of 5443 is the same rock row across the pond as MAPEDIT.745: separate rocks with water gaps, the pond open past its west end; the village frame floats in a featureless grey-green void.

Look at: 5443-close, 5443-play-south

Pictures:
- <storage>/tmp/shots-4b17-b3/MAPEDIT.750/5443-play-north.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.750/5443-play-south.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.750/5443-overview.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.750/5443-close.png

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same as MAPEDIT.745: the rock row across the pond north of 5443 has gaps, and the village frame still floats in a featureless grey-green void.

Look at: 5443-close, 5443-overview

Pictures:
- <storage>/ticket-shots/s1122i-a/MAPEDIT.750/5443-play-north.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.750/5443-play-south.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.750/5443-overview.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.750/5443-close.png

## Batch D4 2026-11-26: not in D4's class

5443 north is a hand line's rapids in the pond (water to water), no door or ring; the miniature census has no row there. Left as it was. Pictures (side-step preview, off screen): <storage>/tmp/d4/shots-after (arch); before: <storage>/tmp/d4/shots-before.

Pipeline 2026-12-01 (ticket cleanup): branch fix/walls-2 gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
