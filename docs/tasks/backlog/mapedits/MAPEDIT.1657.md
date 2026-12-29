---
id: "MAPEDIT.1657"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ec3c4d88b7b42edb5cf99985454f55fe"
requested_at: "2026-12-29T15:40:23Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Your mana and moves bars now show their numbers"}
topic_plan: "self"
fast_check: "hud_top_band_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "cebcf13e97e9 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["hud_top_band_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "cebcf13e97e9 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1657 — mana number not shown in avatar view?? MOVES??

## Request and captured context

```json
{
  "context": {
    "current_room": "117091",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117091"
  },
  "created_at": "2026-12-29T15:40:23Z",
  "description": "mana number not shown in avatar view?? MOVES??",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 154974,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3444,
        27.85,
        1240.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ec3c4d88b7b42edb5cf99985454f55fe",
  "rooms": [
    {
      "authored": {
        "centre": [
          241.25,
          -111
        ],
        "frame": "space:bree",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          241,
          -111,
          0.347826093435287
        ]
      },
      "key": "mume:6790524",
      "map_id": "117091",
      "mmapper_cell": [
        241,
        -111,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:40:30.205Z"
  }
}
```

## What the picture shows

**View**

The camera looks straight north (heading 0), tilted about 46° down, from roughly 28 units up. It is centred on the viewed room, Old East Road (map id 117091), which is also the current room. The player's avatar, Agronom, stands in the lower-middle of the view.

**What is drawn**

- **Ground:** grey cobblestones fill the lane running north-south through the centre and lower half. East of the lane (right of the view) is a flat, dull grey-green area with no stones.
- **Walls:** a dark timber-framed wall or building face runs along the top (north) and upper left (west). A long low dark wall with a raised top edge runs down the right side of the lane, and a stone block stands on the left near the middle.
- **Openings:** orange-lit windows or doors sit in the upper-left and top buildings, and one orange lantern-lit opening is on the far right edge.
- **Props and figures:** a bright street lamp is on the left at mid-height. A dark standing figure is at the top of the lane. Agronom has a cyan ring under its feet, and a separate orange ring lies on the ground to its right, probably a target marker.
- **Labels:** none in the 3D view. The minimap at top right has room names.

**What looks wrong against the request**

The request says the mana number is not shown in the avatar view, and asks about moves. In the avatar panel at top left, only hits show a number ("394/394"). The blue mana bar (around y 68) and the green moves bar (around y 83) have no numbers beside them. The transcript shows the real values (mana 11/92, moves 148/148), so the data exists but the panel does not display it. Also seen: the bug-report box covers the lower centre of the view.

**Likely target**

- The avatar panel in the client UI, not the room geometry. Old East Road (117091) is the room the player was in, so it is the most likely context. Confidence is high that the issue is the panel, and low that any map piece is involved.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Your mana and moves bars now show their numbers.
- The frame under your portrait stays compact while showing mana and moves.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1657.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`hud_top_band_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: hud_top_band_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: hud_top_band_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
