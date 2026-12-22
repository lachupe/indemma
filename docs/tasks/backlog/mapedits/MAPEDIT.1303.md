---
id: "MAPEDIT.1303"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3880f0515f3c6c0ea63d7902a3583d9c"
requested_at: "2026-11-28T11:46:43Z"
closed: "2026-12-02"
---

# MAPEDIT.1303 — exit west could be slopier

## Request and captured context

```json
{
  "context": {
    "current_room": "8536",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8536"
  },
  "created_at": "2026-11-28T11:46:43Z",
  "description": "exit west could be slopier",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 188960,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 358.6,
      "looking_down_degrees": 18.5,
      "position": [
        6878.02,
        90.28,
        233.19
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "3880f0515f3c6c0ea63d7902a3583d9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          456,
          -47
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
          456,
          -47,
          16.3451080322266
        ]
      },
      "key": "mume:6130636",
      "map_id": "8536",
      "mmapper_cell": [
        456,
        -47,
        0
      ],
      "name": "Pebbled Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:46:49.868Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the scene and looks north (heading about 359°), tilted down about 18° at a field of view of 40°. The player figure stands on the pebbled ground in the lower centre, which fits the viewed room, Pebbled Path (8536).

**What is drawn:**
- **Near ground (south, bottom centre):** pale sandy-grey pebbled ground with scattered dark rocks, boulders and white patches.
- **Centre-far (north):** a flat, orange-brown wooden plank platform with low side rails, set at the top of a rise. Its surface is flat, not ramped.
- **Left (west, near to far):** a steep, near-vertical grey rock face rises from the pebbled ground to a sandy plateau on the left. A large pale boulder sits on the plateau edge, and a small tree is on the far left.
- **Right (east):** a tall, sheer grey cliff with ledges, sloping slightly toward the far side.
- **Far background:** tan layered rock walls and grey crags.
- **Markers:** several small yellow arrows stand on the ground and rock, likely exit markers. One at the far left edge points up, one on the wooden platform points down-left toward the player, and others sit on the far plateaus.

**What looks wrong against the request ("exit west could be slopier"):**
- The west side of the viewed room is a sheer rock step to a higher plateau, not a slope. This is the likely problem.
- The wooden platform in the centre is a flat deck with rails, not a ramp, so it is not what the request describes, unless the arrow on it marks the west exit (a guess).

**Also seen:**
- The sheer grey cliff on the east and the steep west face look like flat vertical slabs with no transition.
- The platform's side rails look like thin vertical strips.

**Likely target:** Pebbled Path (8536), the viewed and current room, with the west exit being the left-side rock step. Confidence is moderate: the picture clearly shows a steep west edge, but I cannot confirm from the image alone which arrow marks the west exit.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/hand_20261128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Partly. The way west of Pebbled Path 8536 leads to On a Steep Slope 8543 (now the south half of its cell, MAPEDIT.1304). The rise comes from the relief reading (8543 4.6 over 8536). A hand side in data/world/relief_hand.json (misty-block `sides`: 8543 over 8536 at most 2.4, a walked slope) makes it a gentle climb, but only after the relief reading is solved again (tools/relief_read.py --area=misty-block, the coordinator's call); until then the step stays as it is. Undo: drop that side.

## The user's answer (2026-11-29)

The user: "I would not change the height of the room much, but instead change the slope of the exit going down to the lower room. Make it softer, sloppier."

So no relief re-solve: the relief_hand side (8543 over 8536 at most 2.4) is dropped, and the heights stay as the reading has them (8543 about 4.6 over 8536).

The mechanism that shapes the walk between two rooms of different height is the surface's walked corridor (bake/surface_corridors.py corridor()): its grade is the plates' class grade (surface_recipe.G_WALK: mountains 1.0, hills 0.7), its run bends into an S to reach NEED_PAD x rise / grade, capped at 1.9 times the straight run. No hand knob sets one exit's grade (only a gem's stair does, socket_fit). Proposed smallest general mechanism (not built, waits for a go): a hand `walks` list in data/overlays/land_hand.json, {rooms: [a, b], grade, reason, author, made}, read by walked_pairs() into the pair's info; corridor() then walks at min(class grade, hand grade) and may bend past the 1.9 cap up to what the plates' gap allows, and the side land lays the band beside it at that grade. 8536 west to 8543 at about 0.4 would make the 4.6 rise a long gentle path.

## Built (2026-11-29, the coordinator's go)

The proposal above is built as the user's request: a hand `walks` list in data/overlays/land_hand.json ({id LW.n, rooms [a, b], grade, reason,
author, made}; bake/hand.py read_land_extras() and walk_grades(), one reader). The surface's corridor walks a named pair at the lower of its class
grade and the hand grade and may bend past the 1.9 cap (bake/surface_corridors.py apply_walks(), corridor()); the side land lays the way's band at
that grade (bake/side_land.py way_limits(), walked_ways(), grade_way()). Row LW.1: 8536 <-> 8543 at 0.4, the rooms' heights as they are.
tests/test_hand_walks.py guards the rule. Needs the landing bake; look at 8536 eyes270 and 8543 eyes90.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1303.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
