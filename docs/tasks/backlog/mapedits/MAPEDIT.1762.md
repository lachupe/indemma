---
id: "MAPEDIT.1762"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cf24c58fc057af64066ad25244fe0f66"
requested_at: "2026-12-29T16:13:38Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Picking up several potatoes or other things MUME lists together now works, and growing carrots and potatoes can be picked from the ground list"}
topic_plan: "self"
fast_check: "loot_dialog_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "b062bb5f793a 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["loot_dialog_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "b062bb5f793a 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1762 — examin room does show proper names single and proper positions. We have to use examine instead of lo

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
  "created_at": "2026-12-29T16:13:38Z",
  "description": "examin room does show proper names single and proper positions. We have to use examine instead of look when checking ground for looting later",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 153778,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1040,
        18.82,
        807.63
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "cf24c58fc057af64066ad25244fe0f66",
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
    "received_at": "2026-12-29T16:13:44.579Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0), tilted about 46° down, at a height of about 19 units. It is looking at Vegetable Garden (map id 1482), the current and viewed room. The player stands on the paved path near the centre-bottom of the frame.

**2. What is drawn:**
- **Ground:** A grey stone-flagged path runs north-south through the middle, with a raised curb along its edges. Striped brown tilled soil with green rows lies to the right (east) and left (west) beyond the path. The far north is a dark dirt track.
- **Left (west):** A cluster of golden wheat or grain sheaves at the left edge, near the path.
- **Right (east):** Small green leafy plants growing in the rows, near the middle and far right.
- **Figure:** The player's character stands in the centre of the path with a cyan selection ring under its feet.
- **Faint block:** A grey-green block sits near the bottom right of the frame, possibly a crate; it is hard to read.
- **Overlays:** A "On the ground" window lists Bulb of garlic (x2), Onion and Turnip, with a "Grab all 4" button. A bug-report box with the request text is at the bottom centre. A room label at top left reads "Vegetable Garden #1482" with exits N, E [door], S [door]. A minimap is in the top right.

**3. What looks wrong against the request:**
- **Duplicated names in the examine output (transcript):** "A bulb of garlic with green stems is here." and "A large potato is growing here." each appear twice, and "A carrot is growing here." appears twice too. The request asks for single proper names, so these should each be listed once, with a count or position.
- **Positions missing:** The examine output gives no distinct positions for duplicates, so the request's "proper positions" is not met.
- **Ground list vs examine:** The "On the ground" window groups garlic as x2 but lists onion and turnip once. The examine output includes the golden firm onion and round turnip, so names differ between the two outputs.
- **Also seen:** The bug-report text is cut off ("...ad of look when checking ground for looting later"), and the transcript shows "look" wording where the request says "examine". Some overlay windows overlap the top of the view.

**4. Likely target:** Room 1482 "Vegetable Garden" (map id 1482, key mume:11568071). Confidence is high for the room. Confidence is moderate for the examine-output duplicate lines as the specific issue.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Picking up several potatoes or other things MUME lists together now works, and growing carrots and potatoes can be picked from the ground list.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1762.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`loot_dialog_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: loot_dialog_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: loot_dialog_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
