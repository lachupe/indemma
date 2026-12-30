---
id: "MAPEDIT.1702"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "093a14c24c590f9bfd41216b2f4fe992"
requested_at: "2026-12-29T00:45:20Z"
reporter: "86c4c606"
verification: {"visual": "At 93651 no miniature ground intersects the sentry house floor. The threshold is continuous and the surrounding road remains filled."}
topic_plan: "self"
fast_check: "tests/test_tharbad_small.py"
deep_check: "Regenerate Tharbad miniature on fresh world, check test_tharbad_small_baked.py and compare both reported cameras"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
track: "House kit track"
landed: "ebc5a13ce769 2026-12-30"
---

# MAPEDIT.1702 — this room is still kinda off

## Request and captured context

```json
{
  "context": {
    "current_room": "93651",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "93651"
  },
  "created_at": "2026-12-29T00:45:20Z",
  "description": "this room is still kinda off",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 148246,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 335.9,
      "looking_down_degrees": 49,
      "position": [
        3553.11,
        19.39,
        2205.42
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "093a14c24c590f9bfd41216b2f4fe992",
  "rooms": [
    {
      "authored": {
        "centre": [
          247.8125,
          -172
        ],
        "frame": "",
        "size": [
          0.625,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          248,
          -172,
          0.456021726131439
        ]
      },
      "key": "mume:7600984",
      "map_id": "93651",
      "mmapper_cell": [
        234,
        -182,
        0
      ],
      "name": "Inside a Small Stone Building"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:45:27.429Z"
  }
}
```

## What the picture shows

**View:** The camera stands north-northwest of the room (heading about 336°, north up on the map), looking down about 49° from a moderate height. The viewed and current room is 93651, "Inside a Small Stone Building" (key mume:7600984, mmapper cell 234, -182, 0). Its listed exits are west and down.

**What is drawn:**
- **Floor:** A flat, tan-brown ground inside the room, with a dark grey slab near the centre, labelled "pegs". A small down arrow sits beside it, so the slab probably marks the down exit (a guess).
- **Walls:** Tall tan stone walls run along the left (west side in the view) and across the far side. Their tops have a row of square merlon-like blocks. The near wall on the right is low and grey.
- **Door:** A dark brown wooden door is set into the left wall, about midway along it.
- **Outside:** A large grey-blue cobbled area lies to the right and lower right, with a grey-blue stone border running along the wall line. A wooden post or gibbet stands at the top left, outside the walls.
- **Figure:** A small player figure stands near the bottom centre.

**What looks wrong against the request ("this room is still kinda off"):**
- The room's walls are much taller and bulkier than the "single rectangular room" with plain stone walls described in the room text. The merlon blocks along the top do not match a small sentry box.
- The dark "pegs" slab stands out as a grey patch on the floor rather than a feature of the room.
- The room's floor and the surrounding cobbles do not read as one continuous level. The room looks sunken or offset.
- Also seen: a floating wooden post at the top left, and an arrow standing in for the down exit.

**Likely target:** Room 93651, "Inside a Small Stone Building", is almost certainly the subject, since it is the viewed room and the request uses the word "room". Confidence is high for the room. The specific piece (walls, floor slab, or level) is uncertain.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In 93651 keep the town miniature's street fill outside the sentry house floor. Check the original cameras of MAPEDIT.1702 and the linked MAPEDIT.1703.
- Keep the threshold and street continuous. Rebuild and check all three generated pieces against the same freshly baked layout.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1702.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-30

The user, 2026-12-30: "Tickets and send to corresponding sessions". Goes to the House kit track. Fix written by Hardening, not reviewed: commit e956a6d015 on origin/fix/reports-models-1230 (Tharbad miniature rebuilt; the three models of Bake 2 were made without cc32e7ab24). Take that commit alone: the branch also holds Curving Bridge work that is not finished.

## Note 2026-12-30

Reviewed by House kit by reading (builder: Hardening). On branch house-kit/after-bake2-1230 @ c8214242b8, for the bake after Bake 2. The commit rebuilds the three models only; test_tharbad_small passes, so they match the generator of cc32e7ab24. Not closed: test_tharbad_small_baked and both reported cameras after the bake.

## Note 2026-12-30

Gate of house-kit/after-bake2-1230 @ c8214242b8 on the old world: red (7 Python modules, 5 smokes, none names a file of these three fixes). To be gated again once Bake 2 is on main; not handed over for landing before that.

## Verification 2026-12-30: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 93651-player: the street no longer covers the floor, but a brown beam still lies across the floor of the sentry house, from the south wall to the middle of the room.

Pictures:
- <storage>/topics/mapfix-1230/shots/MAPEDIT.1702/93651-player.png
- <storage>/topics/mapfix-1230/shots/MAPEDIT.1702/93651-overview.png
