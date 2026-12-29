---
id: "MAPEDIT.1747"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bbb6db9a87f48eed6b899ca4f9274c03"
requested_at: "2026-12-29T15:49:33Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The buttons for marking a figure as a friend or not to be angered are removed"}
topic_plan: "self"
fast_check: "examine_popup_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "a78f4af75334 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["examine_popup_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "a78f4af75334 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1747 — remove the mark as friend do not anger not a friend etc

## Request and captured context

```json
{
  "context": {
    "current_room": "1885",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1885"
  },
  "created_at": "2026-12-29T15:49:33Z",
  "description": "remove the mark as friend do not anger not a friend etc",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 188762,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1789,
        25.93,
        836.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "bbb6db9a87f48eed6b899ca4f9274c03",
  "rooms": [
    {
      "authored": {
        "centre": [
          138,
          -86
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
          138,
          -86,
          1.00925612449646
        ]
      },
      "key": "mume:15015052",
      "map_id": "1885",
      "mmapper_cell": [
        138,
        -86,
        0
      ],
      "name": "The East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:49:45.641Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks straight north (heading 0) from high above, tilted about 46° down, at about 26 units height. It is centred on The East Road (map id 1885), which is both the current and viewed room.

**2. What is drawn:**
- **Ground:** Olive-green grass fills the frame. A dark-grey dirt road runs east-west across the middle, with ruts and a lighter edge.
- **Figures:** A Trim Bounder stands on the road right of centre, labelled "Trim Bounder", with a cyan selection ring. A second, dimmer figure with a cyan ring stands on the road left of centre.
- **Walls, doors, buildings, water, stairs:** None are visible in the 3D view.
- **Overlays:** A "Trim Bounder" dialog covers the upper centre. Its top row holds Consider, Ask, Give, Say, Nod, Follow Trim Bounder, Group and Track. Its bottom row, at about y 340 and x 590–885, holds three buttons: "Mark as friend", "Do not anger" and "Not a friend". A bug-report text box sits at bottom centre, reading "e the mark as friend do not anger not a friend etc". A minimap is at top right, and a chat log at left.

**3. What looks wrong against the request:** The request asks to remove the mark-as-friend controls. The three buttons "Mark as friend", "Do not anger" and "Not a friend" in the Trim Bounder dialog's bottom row (about x 590–885, y 340) are the ones it names. The "etc" may also cover other buttons in that dialog, but the picture does not make that clear.

**Also seen:** The text typed into the bug-report box is the request itself, so it is not part of the scene. No broken geometry, gaps or floating pieces appear on the road or grass.

**4. Likely target:** The three buttons in the Trim Bounder dialog, which are UI elements rather than map rooms. I am fairly confident (about 80%) of this. No captured map piece is implicated. The only captured room is The East Road (1885), which is the viewed room but is not the subject of the request.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The buttons for marking a figure as a friend or not to be angered are removed.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1747.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`examine_popup_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: examine_popup_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: examine_popup_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
