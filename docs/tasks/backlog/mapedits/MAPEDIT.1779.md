---
id: "MAPEDIT.1779"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "174121429584b1c7579e722f68496ba6"
requested_at: "2026-12-29T23:54:18Z"
reporter: "86c4c606"
verification: {"visual": "Check the reported room after the next bake"}
topic_plan: "self"
fast_check: "python test of the rule or hand rows"
deep_check: "look at the baked room"
track: "House kit track"
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"]
landed: "0e7a4eaacb52 2026-12-30"
landed_work: "0e7a4eaacb52"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# MAPEDIT.1779 — What the heck is this patches on the wall to make it this narrow?

## Request and captured context

```json
{
  "context": {
    "current_room": "1670",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1670"
  },
  "created_at": "2026-12-29T23:54:18Z",
  "description": "What the heck is this patches on the wall to make it this narrow?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 160474,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 351.6,
      "looking_down_degrees": 20.6,
      "position": [
        230.88,
        11.99,
        877.68
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "174121429584b1c7579e722f68496ba6",
  "rooms": [
    {
      "authored": {
        "centre": [
          40.15625,
          -88
        ],
        "frame": "space:the-grey-havens",
        "size": [
          0.3125,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          40,
          -88,
          0
        ]
      },
      "key": "mume:16388859",
      "map_id": "1670",
      "mmapper_cell": [
        40,
        -88,
        0
      ],
      "name": "Well Passage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T23:54:25.033Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about (231, 12, 878) and looks north (heading 351.6°, slightly west of north), tilted about 21° downward, with a 40° field of view. It is roughly at street height, looking down a narrow lane. The viewed and current room is Well Passage (map id 1670).

**What is drawn:**
- **Ground:** Pale grey cobbles run down the middle of the lane. A dark stone floor fills the foreground and right side. Stone steps sit at the lower right, near the bottom of the frame.
- **Walls:** Cream-white stone walls line both sides. On the left (west) a tall wall with arched windows and a pointed niche runs toward the far end. On the right (east) a higher wall with arched windows and a dark slate-roofed building rises above it. Near the camera, two pale pier-like blocks stand on either side of the lane, close to the figures, and look like added stubs narrowing the passage.
- **Props:** A green-rimmed well or fountain sits upper left. A wooden cart is on the right. Trees are on the upper right. A dim, semi-transparent grey slab fills the lower right.
- **Figures:** Two labelled figures, "Elven lieutenant" and "Elven guard", stand in the centre of the lane. A teal ring marks the ground beneath them.
- **Minimap:** Top right, showing the wider area; not part of the 3D scene.

**What looks wrong against the request:** The request asks what the "patches on the wall" are that make the street this narrow. The two pale pier-like blocks flanking the lane in the foreground (around the centre-left and centre-right, below the figures) appear to be the patches. They look like extra wall stubs protruding into the passage, not part of the main wall line.
- **Also seen:** The translucent grey slab in the lower right looks like a broken or ghost piece. Its edges are hard to read, and it may be a stray geometry overlay.

**Likely target:** Well Passage (1670), the only captured room. I am fairly sure of this, since it is the viewed room. I am less sure that the two foreground pier blocks are the exact pieces the player means. That is an inference from their position and shape, not something the picture confirms.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Well Passage (1670) has no pale pier blocks standing into the lane.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1779.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-30

Goes into the bake after Bake 2 (package wide1230 was frozen before this report).

## Assignment 2026-12-30

The user: "3 Yes, that is a mistake, file a ticket assign to grey havens session. I hope it will be back soon." So this ticket belongs to the session House Kit Grey Havens and waits for it. It was not running at 02:00 on 30 December.

## Note 2026-12-30

The only bay_kit profile in either town added four projecting blocks in front of existing wall runs. Removed it. Before and after room 1670 stays at 40.15625,-88 with 5 m between wall axes, 1.6 m road now throughout instead of 2.5/1.6/2.5. Retained both openings and 14 cm lamp clearance after static review caught loss of lamp on a narrower plot. Undo by restoring the 1670 profile. Verify report view and eye level after landing.

## Note 2026-12-30

Gate 0e7a4eaacb passed and linked to FEAT.851 in Bake request 5de9d59cdc29. Verified on wide1230 world with new profile in storage/readings/havens-replace/arch30/h-patches.png and h-passage.png. Four projections gone, worn lamp visible on west pavement, both ends open. Separate short crenellated infill southeast and rail northeast referred to House Kit partner for origin and scope, message 30c8d2154311. Preserve existing layout.

## House kit check 2026-12-30

Fix 58ade96080 is on main; the Grey Havens architect has seen the pictures.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
