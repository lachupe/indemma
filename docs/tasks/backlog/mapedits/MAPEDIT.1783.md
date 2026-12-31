---
id: "MAPEDIT.1783"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a5d268e4ee7611ab00b9c4b711709628"
requested_at: "2026-12-30T00:07:30Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Left click a person, corpse, loot, door and plant in first and third person: each does what it does from the high view", "visual": "Seen in the game: each does what it does from the high view"}
topic_plan: "self"
fast_check: "click_views_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "cc36373570c6 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["click_views_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "cc36373570c6 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "cc36373570c6 2026-12-30", "scope": "c9a790223da9465c9aea478aade66262e9a32d5b4765bf2757115e1e5109013a", "cameras": ["1482|1040:8.73:797:200.7:21.1"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1783/d5c91175fee39bb96a4a383bc524716dc7e4804aa40c29cbc19f0009ed6361c9-2026-12-31-1482-player.png", "<keep>/finds/after-pictures/MAPEDIT.1783/2f4173be1bd8eb75a30bf01693aa4b95b15f940bc0ba44d4fa1251c13071115e-2026-12-31-1482-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1783/bf0e93dde02b3572a1739a3bd37f411ca3bde1a15b0b9e66f8363706c00a5883-2026-12-31-door-1-before.png", "<keep>/finds/after-pictures/MAPEDIT.1783/94369c81103261ee4563a7be3455fc0c849b87b15c35d67d4748fc19192df790-2026-12-31-door-2-double-clicked.png", "<keep>/finds/after-pictures/MAPEDIT.1783/4d35859558021c91aa347336dbc8bba9e100530868802563fb1a6d8fe8a561f5-2026-12-31-person-00-left-clicked.png", "<keep>/finds/after-pictures/MAPEDIT.1783/5cf7e28eda2f5d4df99297cb5fd9a5e14602c117d822519c3d0c5424847b95f2-2026-12-31-plant-left-clicked.png"], "condition": "Seen in the game: each does what it does from the high view", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes, in first person: double click on the door sends 'open exit north' (console line), left click on the orc opens its card with a dashed ring, left click on the plant opens 'On the ground' with the items. The door leaf does not move in the picture: no MUME answers in the test"}
closed: "2026-12-31"
---

# MAPEDIT.1783 — i got to be able to click things in FPS too!

## Request and captured context

```json
{
  "context": {
    "current_room": "1482",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1482"
  },
  "created_at": "2026-12-30T00:07:30Z",
  "description": "i got to be able to click things in FPS too!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 108338,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 200.7,
      "looking_down_degrees": 21.1,
      "position": [
        1040,
        8.73,
        797
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a5d268e4ee7611ab00b9c4b711709628",
  "rooms": [
    {
      "authored": {
        "centre": [
          91,
          -85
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
          91,
          -85,
          1.55952787399292
        ]
      },
      "key": "mume:11568071",
      "map_id": "1482",
      "mmapper_cell": [
        91,
        -85,
        0
      ],
      "name": "Vegetable Garden"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:07:36.550Z"
  }
}
```

## What the picture shows

**View:** The camera stands in the Vegetable Garden (map id 1482) at about 8.7 units high, heading 200.7° (roughly south-southwest), tilted about 21° downward with a 72° field of view. The player is in the room, looking at its ground and the building behind it. The crosshair sits at the centre of the picture.

**What is drawn:**
- **Ground:** dark, night-lit earth in the foreground and lower centre, with a grey-brown patch under the items.
- **Items (centre, near):** a small cluster on the ground: a woody evergreen plant (top, label "woody evergreen..."), a many-branched shrub (left, label "many-branched..."), a bulb of garlic, a carrot, a potato and an onion, each with a floating name label. A dark grey block sits just below the cluster.
- **Building (far, ahead):** a plastered house wall with a green wooden door on the left and a lit four-pane window on the right, under a thatched roof edge.
- **Left and right:** a stone wall and a thatched or fenced structure on the left, and dark rocks and a tree or bush on the right.
- **Overlays:** a context panel "On the ground (9 things)" hangs over the right side of the view. A "bug report" text box with typed text sits across the lower middle, partly covering the item list. A bottom prompt reads "Open fence · e". Exit tags read N, E[door], S[door].

**What looks wrong against the request:**
- The request asks that items be clickable in first-person view. The ground items show labels but no hover highlight or selection, so the mouse-look view does not appear to pick them up.
- The item list says 9 things, but only six are labelled in the 3D view; the second bulb, carrot and potato are stacked under single labels, and the turnip is not labelled at all.
- Also seen: the bug report box covers part of the item list; the dark grey block under the items looks like an unlabelled placeholder.

**Likely target:** The ground item cluster in Vegetable Garden (map id 1482), with high confidence. Confidence that the problem is in the item picking, rather than the room geometry, is moderate.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Left click a person, corpse, loot, door and plant in first and third person: each does what it does from the high view.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1783.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: click_views_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: click_views_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Retake 2026-12-31

The verifier could not answer from the pictures (tools/verify_tickets.py apply): in first person a left click opens the card of the person and the corpse and the window of the things on the ground, but the door picture shows only the hint '2xL toggle' and no effect of a click
Missing view: first person at eye height toward a closed door, before and after the double left click: the open/close command in the Log and the door leaf changed
Capture plan: bdb24d8003b6c090cde74454b0b9a8210b323c0078351d853089b563b29a9f4d

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1783/d5c91175fee39bb96a4a383bc524716dc7e4804aa40c29cbc19f0009ed6361c9-2026-12-31-1482-player.png
- <keep>/finds/after-pictures/MAPEDIT.1783/2f4173be1bd8eb75a30bf01693aa4b95b15f940bc0ba44d4fa1251c13071115e-2026-12-31-1482-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1783/bf0e93dde02b3572a1739a3bd37f411ca3bde1a15b0b9e66f8363706c00a5883-2026-12-31-door-1-before.png
- <keep>/finds/after-pictures/MAPEDIT.1783/94369c81103261ee4563a7be3455fc0c849b87b15c35d67d4748fc19192df790-2026-12-31-door-2-double-clicked.png
- <keep>/finds/after-pictures/MAPEDIT.1783/4d35859558021c91aa347336dbc8bba9e100530868802563fb1a6d8fe8a561f5-2026-12-31-person-00-left-clicked.png
- <keep>/finds/after-pictures/MAPEDIT.1783/5cf7e28eda2f5d4df99297cb5fd9a5e14602c117d822519c3d0c5424847b95f2-2026-12-31-plant-left-clicked.png
