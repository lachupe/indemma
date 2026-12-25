---
id: "MAPEDIT.1480"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a78033f4e899772e05fa44b31dbfb013"
requested_at: "2026-12-19T23:32:57Z"
verification: {"visual": "Walk in and out of 117690, orbit, change zoom and return from cache. Compare successive frames."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Log wall, terrain and floor transforms through entry and cutaway, checking coincident surfaces and gaps."
deep_check: "Walk in and out of 117690, orbit, change zoom and return from cache. Compare successive frames."
landed: "89cca6448a11 2026-12-22"
landed_work: "e545d9f8942c"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["structure_dial_smoke"], "remaining": "motion, the user's look", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "89cca6448a11 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 89cca6448a11 b0cf82ae2f8710ca the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1480 — Why are the walls jumping together with terrain? I guess we shall replace inner stuff with what nbew

## Request and captured context

```json
{
  "context": {
    "current_room": "117690",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117690"
  },
  "created_at": "2026-12-19T23:32:57Z",
  "description": "Why are the walls jumping together with terrain? I guess we  shall replace inner stuff with what nbew kit offers instead?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 157874,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 7.3,
      "looking_down_degrees": 20,
      "position": [
        3404.85,
        10.36,
        1227.5
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "a78033f4e899772e05fa44b31dbfb013",
  "rooms": [
    {
      "authored": {
        "centre": [
          239,
          -110
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          239,
          -110,
          0.152173906564713
        ]
      },
      "key": "mume:12574319",
      "map_id": "117690",
      "mmapper_cell": [
        239,
        -110,
        0
      ],
      "name": "A Small House"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:33:03.312Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-southwest of the room and looks north, heading 7.3° (almost due north, slightly east). It looks down 20° from about 10 units up, with a 40° field of view. The viewed room is "A Small House" (map id 117690), and the player figure stands in its centre.

**What is drawn:**
- **Ground:** Cobblestone paving inside the walled yard, a slightly darker cobble band outside its south edge, and pale wooden planks to the west. Dirt or grass lies beyond.
- **North (far):** A tall wooden plank wall with a grey, untextured slab section in its lower middle. Stone pillars stand at the north corners.
- **East (right):** Wooden planks above and a camouflage-patterned (orange/dark) lower panel. A stove with a warm glow stands against it near the middle-right, and a cot or bed sits outside the wall beyond.
- **West (left):** Wooden planks above and the same camouflage-patterned lower panel, with a crate or barrel near the back-left.
- **South (near):** No wall. The room is open to the outer cobbles.
- **Props:** A wooden table with stools in the far north-east corner, a barrel near the north-west wall, and a cyan ring marking the player.
- **Beyond:** A large thatched building to the north, a hedge to the north-west, and a wheeled vehicle at the far top-right, outside this room.

**What looks wrong against the request:**
- The lower camouflage panels on the east and west walls sink into the ground, and their bases meet the terrain at different heights. This is the "walls jumping together with terrain" the request describes.
- The south-east corner of the east wall runs down into the outer paving and a grey step, so it appears to merge with the terrain there.
- The inner floor sits higher than the outer cobbles, so the room looks sunken.
- The grey north slab looks untextured compared with the planks around it.

**Also seen:**
- The south side has no wall, so the room looks open on one side.
- A dark gap sits at the far left edge of the wooden planks.

**Likely target:** The request points at the walls and floor of room 117690 "A Small House". I am fairly confident (about 80%) because it is the only captured and viewed room. The interior props (table, stove, bed, barrel) are the "inner stuff" the request would replace.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- Walls stay fixed to the room floor as terrain and cutaway visibility change. The inner and outer faces share openings. The floor, threshold and nearby furnishings remain visible and stable.

### Investigation, 2026-12-20

Small House 117690. The still shows exposed lower faces. Motion requires reproduction. Inspect InsideOnly changes, floor elevations and terrain faces separately from the texture report.

See [House kit acceptance](../../../plan/house-kit-track.md#topic-acceptance).

## Processing and acceptance

Keep with the held Bree prototype for diagnosis. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. The room renderer now places the retaining face at the measured lining. Inspect movement and zoom before acceptance.

2026-12-20, local prototype a7ed1c322c. Measured panels on a raised tier that began 5.35 m above the common room floor and shifted 1 m sideways. New storey panel coordinates use the plot. The Pony panels reach 4.60 m above the level floor. All-plan sweep passed on installed data. Keep for visual review.

2026-12-20, regenerated prototype only. Second trial views in storage/bree-fit1/northwall.png and common.png show the same horizontal beam. The exterior bank is still visible above and in front of it from some cameras. Keep for user inspection.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1480.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. The wall seat and opening regression in 2aed82b559 covers changes of grade. Check for lateral movement too. Keep individual visual acceptance pending.

## Note 2026-12-22

Cause found 2026-12-22, storage topics/feat-633/review-43/claude-1221/partial-reports.md. The pale see-through shelf is the front window: its pane edges glow (house shader, with PERF.183). Being fixed on fix/partial-reports-1222.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): stills cannot show this: whether the walls jump with the terrain needs motion (walk in and out, orbit, zoom). The second ask is visible: 117690-player shows the inner walls replaced by the house kit's plaster and stone walls, no old plank and camo walls.
Missing view: room 117690, a recording walking in and out and orbiting the courtyard, then returning, watching the walls against the terrain
Capture plan: aa496f2ede4c276b133ac6e91b3687486ae901fe309de4ef34ac2873eddee48d

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: structure_dial_smoke
- remaining: motion, the user's look
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
