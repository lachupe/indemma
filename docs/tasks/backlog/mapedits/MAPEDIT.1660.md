---
id: "MAPEDIT.1660"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3cde4047b3d25bb7a286a074ab9ff92a"
requested_at: "2026-12-28T17:15:13Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Windows left of the status corner can now be dragged and resized further down"}
topic_plan: "self"
fast_check: "window_escape_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "399c44be83a2 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["window_escape_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "399c44be83a2 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1660 — cannot resize the window in lower direction

## Request and captured context

```json
{
  "context": {
    "current_room": "69",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "69"
  },
  "created_at": "2026-12-28T17:15:13Z",
  "description": "cannot resize the window in lower direction",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 134848,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 306.6,
      "looking_down_degrees": 8.7,
      "position": [
        29,
        -8.06,
        24
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "3cde4047b3d25bb7a286a074ab9ff92a",
  "rooms": [
    {
      "authored": {
        "centre": [
          28,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -2
        ]
      },
      "key": "mume:5880434",
      "map_id": "69",
      "mmapper_cell": [
        25,
        -36,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T17:15:19.631Z"
  }
}
```

## What the picture shows

**View**
The camera stands in the viewed room, Kizdin Crafts (map id 69), at height about 8 above the floor. It looks northwest (heading 306.6°, between west and north) and tilts about 9° downward. The room's exits are west and down, and the player is the current room.

**What is drawn**
- **Left, near:** a tall dark arch opening with a thick sandstone pillar, leading toward the west exit.
- **Centre and right, far:** sandstone block walls with carved, recessed panels and small orange diamond ornaments set high on the wall.
- **Floor:** tan flagstones with darker slabs, sloping into a raised stone ledge or step at the lower right.
- **Right, near:** a pillar-like carved column and a small glowing orange marker.
- **Floating marker:** a small downward arrow near the bottom centre-right, probably the "down" exit.
- **Top right:** a minimap with a "Blue Mountains" label and the player marker, plus a day/night clock reading 02:52 Night.
- **Centre:** a "Field Intel" window with a bug-report box overlaid on it.

**What looks wrong against the request**
The request is "cannot resize the window in lower direction." It concerns the Field Intel window, not the map.
- **Field Intel window**, centred at about x 553–1128, y 630–988: its bottom edge sits near y 988 and its resize corner near the bottom-right. Dragging that edge downward apparently fails. The request does not say what should happen instead.
- **Bug-report box**, about x 740–1180, y 838–880: it overlaps the Achievements text, hiding lines such as "You have never hit anyone with a weapon" and "You have never cast...". This is an overlap, not a map problem.

Also seen: nothing on the map looks broken. The downward arrow is an exit marker, not a defect.

**Likely target**
- The Field Intel window, not a room. Confidence: high.
- Kizdin Crafts (map id 69) is the viewed room and the only captured room. It is shown only as background context, so confidence that it is the subject is low.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Windows left of the status corner can now be dragged and resized further down.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1660.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`window_escape_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: window_escape_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: window_escape_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
