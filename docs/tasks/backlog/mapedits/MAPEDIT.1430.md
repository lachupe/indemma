---
id: "MAPEDIT.1430"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a62a9393a32d28a8f3e77780903f8f2b"
requested_at: "2026-12-11T12:17:31Z"
landed: "f5a82fefba79 2026-12-12"
asked_user: "2026-12-16 f5a82fefba79 7c871adde1b7f093 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
closed: "2026-12-18"
---

# MAPEDIT.1430 — I thought we rendered a metal stair

## Request and captured context

```json
{
  "context": {
    "current_room": "5615",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5615"
  },
  "created_at": "2026-12-11T12:17:31Z",
  "description": "I thought we rendered a metal stair",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 38544,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 40.8,
      "looking_down_degrees": -7.8,
      "position": [
        4832.16,
        1.14,
        479.67
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "a62a9393a32d28a8f3e77780903f8f2b",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -65
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -65,
          0
        ]
      },
      "key": "mume:10141",
      "map_id": "5615",
      "mmapper_cell": [
        328,
        -65,
        0
      ],
      "name": "On a Landing"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:17:37.237Z"
  }
}
```

## What the picture shows

**View:** The camera is low, near floor height (y 1.14), looking north-east (heading 40.8°) and tilted slightly down (-7.8°). The viewed room is 5615 "On a Landing". The spiral stair is near the centre of the view, so it is probably in that room, but this is a guess from the room name.

**What is drawn:**
- **Stair:** A spiral staircase with a dark brown wooden central post and wooden treads. The treads are wood-grained, not metal. They rise from the lower left, wind round the post, and continue up into the ceiling at the top of the frame.
- **Pit:** The stair base sits in a sunken square of olive-green floor. Its edges are dark and bevelled, and several grey-brown rocks sit around its rim, with two at the front corners.
- **Floor:** Grey-beige flagstone around the pit, lighter toward the right.
- **Walls:** Sandstone-like blocks with a horizontal band of trim at mid height. The wall ahead (north-east) runs across the middle, the left wall is to the north-west, and the right side (south-east) has a stone arch.
- **Right side:** Beyond the arch is a dark blue hanging or curtain, with a carved panel to its left.
- **Ceiling:** Wooden planks and beams, with heavy beams crossing the top of the frame.

**What looks wrong against the request:**
- The request says "metal stair", but the stair is rendered in wood (brown treads and post). It should be metal if the request is taken at face value.

**Also seen:**
- A small pale arrow glyph sits at the left edge of the green pit, near the bottom of the frame. It may be an exit marker.
- A rectangular beam at the top left looks like it floats in front of the ceiling.
- The stair's bottom treads appear to end inside the sunken pit rather than meeting the floor.

**Likely target:** Room 5615, "On a Landing" (map id 5615, key mume:10141), most likely its stair piece. Confidence is moderate: the room is the viewed room and its name fits a stair, but the picture alone does not confirm which room holds the stair.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1430.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Handoff

Branch temple/job-d-small (2026-12-11): question back with proof, no change; see <storage>/temple-deep-1211/job-d-notes.md (MAPEDIT.1430).
- 2026-12-11 the user's decision (asked in the session, recommended option): "Carved stone": the stair 5614-5615-5625 is a stone spiral as the room text says ("carved from the bone of the hills"); the wood default for hewn-rock rooms goes; the iron spiral stays in 5613/5619.
- Branch temple/job-e-stairs (2026-12-11): RoomWays.derive() reads a way's material from any sentence naming its kind (the word nearest the kind's), else from its rooms' build (stone or rock walls, a stone masonry: stone; timber: wood), else the terrain (ADR 0330); 5614/5615's hewn-rock walls make the stair 5611-5614-5615-5625 stone, drawn as the stone spiral model where it fits. Rule test tests/way_kind_rules_smoke.gd. Needs the bake.

## Acceptance 2026-12-17: done

The user's words (tools/accept.py, 2026-12-17-2232.json):

> Its s
