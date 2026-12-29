---
id: "MAPEDIT.1650"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7a9b07e5ccdc53f88dc1d32f53011496"
requested_at: "2026-12-29T15:33:05Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "In the Halls of Awaiting the quick action bar offers Leave instead of the pray buttons"}
topic_plan: "self"
fast_check: "tutorial_offers_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "7ffce2a83127 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["tutorial_offers_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "7ffce2a83127 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1650 — the quick actions are not correct. In this place you first have to "leave"

## Request and captured context

```json
{
  "context": {
    "current_room": "18052",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18052"
  },
  "created_at": "2026-12-29T15:33:05Z",
  "description": "the quick actions are not correct. In this place you first have to \"leave\"",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 142348,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        -461,
        26.25,
        1256.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "7a9b07e5ccdc53f88dc1d32f53011496",
  "rooms": [
    {
      "authored": {
        "centre": [
          -3,
          -112
        ],
        "frame": "space:halls-of-awaiting",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:halls-of-awaiting",
        "position": [
          -3,
          -112,
          0
        ]
      },
      "key": "mume:4489332",
      "map_id": "18052",
      "mmapper_cell": [
        -3,
        -112,
        0
      ],
      "name": "Halls of Awaiting"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:33:12.251Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0, north up on the map) from a high oblique angle, about 26 units up and tilted about 46° down, with a 40° field of view. The player's current room is 18052, Halls of Awaiting, which is the viewed room.

**What is drawn:**
- **Ground:** Dark brown-grey flagstones fill the centre and lower half of the view. The floor is mostly unlit and has a warm glow from the north-centre.
- **North (far, top of view):** A tall grey brick wall runs across the upper right. Behind a low stone parapet with arched, narrow windows sits a dark wooden throne-like chair with a small lit brazier or fire at its base.
- **Figures:** A figure labelled "Steward" stands near the north parapet, marked with a ring. A second, unlabelled figure stands lower centre-right, also ringed in cyan.
- **Props:** A "chessboard" lies on the floor left of centre. A dark box or chest sits at the lower right. An orange ring is drawn on the floor left of centre.
- **East and west edges:** Pale stone walls or pillars frame the right and left edges of the room.
- **Minimap (top right):** Grey squares show the current room with neighbouring rooms to the east, west, north and south.

**What looks wrong against the request:**
- The quick-action bar at the bottom (Pray Fornost, Pray Tharbad, Pray Bree, Pray Tower Hills) and the combat buttons (Kill, Bash, Bash target, Bash dis, Open, Close, Unlock, Lock, Flee) are shown for this room. The request says that in this place the player must first "leave". The bar does not offer a leave action, so it is the likely wrong element.
- The bug-report box contains the text the player typed: "not correct. In this place you first have to 'leave'".

**Also seen:** The orange ring on the floor and the cyan rings around figures look like overlay markers rather than scenery. Nothing is visibly broken in the 3D room itself.

**Likely target:** The quick-action bar (the Pray and combat buttons) in room 18052, Halls of Awaiting. I am fairly confident (about 75%) about the bar, since the request names an action set and the bar is the only quick-action display visible. The exact fix (a "leave" action) is a guess from the request's wording.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In the Halls of Awaiting the quick action bar offers Leave instead of the pray buttons.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1650.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`tutorial_offers_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: tutorial_offers_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: tutorial_offers_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
