---
id: "MAPEDIT.1761"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "25bed250b2139ef1ee7d99a5436f5533"
requested_at: "2026-12-29T16:12:57Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Picking up several potatoes or other things MUME lists together now works, and growing carrots and potatoes can be picked from the ground list"}
topic_plan: "self"
fast_check: "loot_dialog_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "1a723f172d33 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["loot_dialog_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "1a723f172d33 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1761 — two potatoes on the groud, but I have to get potatoe so get does NOT work when i click on the button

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
  "created_at": "2026-12-29T16:12:57Z",
  "description": "two potatoes on the groud, but I have to get potatoe so get does NOT work when i click on the button. damn",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 154106,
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
  "request_id": "25bed250b2139ef1ee7d99a5436f5533",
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
    "received_at": "2026-12-29T16:13:05.092Z"
  }
}
```

## What the picture shows

**View**

The camera stands high above the Vegetable Garden (map id 1482), looking north (heading 0) and tilted down about 46 degrees. The player's character stands near the lower-centre of the view, with a cyan ring under the feet. The viewed room is 1482.

**What is drawn**

- **Ground:** Grey-brown flagstone path runs diagonally from lower-centre up toward the top-right. Green-brown earth with raised tilled rows fills the right and far side, with patches of grass in the foreground.
- **Left edge:** Tall pale wheat or hay sheaves stand on the ground at the left.
- **Plants:** Small green leafy crops (carrots or turnips) grow in the rows on the right, and a few stand near the top-right.
- **Lower-centre:** A small brown structure or crate sits on the ground near the bottom.
- **Item label:** A sprite of a potato lies on the ground at lower-right of centre, with a floating "potatoes" label beneath it. Part of the label is hidden behind the bug-report box.
- **Fence:** A fence line is referred to in the bottom-right prompt "door: e · fence", but no clear fence is visible in the 3D view.
- **UI overlays:** An "On the ground" panel lists bulbs of garlic, carrots, potatoes (marked "left"), onion and turnip, with a "Grab all 5" button. An action prompt reads "Open fence · e".

**What looks wrong against the request**

- The request says two potatoes lie on the ground, but the "On the ground" panel shows only one Potatoes entry, marked "left", and the transcript's "get potatoes" reply is "You can't find any potatoes."
- The request says "get" does not work when clicking the button. In the panel the button is "Grab all 5", which does not match the two potatoes. It should be a per-item get for potatoes.
- Also seen: the "potatoes" label is partly covered by the open bug-report box.

**Likely target**

- Room 1482, Vegetable Garden, is the viewed room. Confidence: high.
- The transcript's "two potatoes here" line comes from a Vegetable Garden room reached by moving south. It is not among the captured rooms, so I cannot confirm it is 1482. Confidence: medium-low.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Picking up several potatoes or other things MUME lists together now works, and growing carrots and potatoes can be picked from the ground list.
- Picking up several things MUME lists together works.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1761.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
