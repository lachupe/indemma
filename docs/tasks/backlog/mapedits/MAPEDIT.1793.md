---
id: "MAPEDIT.1793"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d61705abcaf201eb3df4dfb5e56d9ee8"
requested_at: "2026-12-30T00:17:39Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Open skills and spells first, then read MUME help: the whole list is shown and help does not replace it", "visual": "Seen in the game: the whole list is shown and help does not replace it"}
topic_plan: "self"
fast_check: "skills_window_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "a381d8865924 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["skills_window_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "a381d8865924 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
stage: "shots"
stage_note: "Missing to close: the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 Open skills and spells first, then read MUME help: the whole list is shown and help does not replace it"
---

# MAPEDIT.1793 — first opening of the skills and spell showed just cure light

## Request and captured context

```json
{
  "context": {
    "current_room": "2051",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2051"
  },
  "created_at": "2026-12-30T00:17:39Z",
  "description": "first opening of the skills and spell showed just cure light",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 150918,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 277.2,
      "looking_down_degrees": 22.1,
      "position": [
        1471.84,
        18.68,
        849.61
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d61705abcaf201eb3df4dfb5e56d9ee8",
  "rooms": [
    {
      "authored": {
        "centre": [
          117,
          -88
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
          117,
          -88,
          2.79381799697876
        ]
      },
      "key": "mume:5335815",
      "map_id": "2051",
      "mmapper_cell": [
        117,
        -88,
        0
      ],
      "name": "Far Downs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:17:45.677Z"
  }
}
```

## What the picture shows

1. **View:** The screenshot is mostly a client UI overlay, not a plain map view. The camera heading is 277.2° (almost due west, slightly north), tilted down 22.1°, at height about 18.7 with a 40° field of view. The viewed room is Far Downs (map id 2051), which is also the current room. The camera position (about 1472, 849) is far from the room's position (117, -88), so the view may not be centred on that room.

2. **What is drawn:** A large dark "Skills and spells" panel covers the centre of the picture. It has a search field, a Refresh button and a close button. Below it is a table with a list of 17 skills (Attack through Wilderness, each with a "+ Put in Slot" button, a knowledge level and a percentage bar) and a list of 7 spells. Only five spells are visible: Armour, Bless, Breath of briskness, Cure serious and Remove poison. Pick is highlighted in blue. A small "bug report" text box sits over the spell rows, containing "...ning of the skills and spell showed just cure light". On the left is a dark transcript panel with the text "Cure light *Superb Easy Cleric 10 Very short". The right side shows a grassy 3D scene, a minimap with a white player dot and labels "Greenholm" and "Inn of the Seven Stars", and the status bars.

3. **What looks wrong against the request:** The request says the first opening of the skills and spell window showed only Cure light. In the picture, the spell list shows Cure serious ("In Slot 10") and no Cure light row among the visible spells. The count says "SPELLS (7)" but only five rows are visible, so the list may be scrolled or cut off. Cure light appears only in the transcript text, not in the window. This is a guess from the picture alone.
   Also seen: the spell list appears to be scrolled, and the bug-report box covers the Armour and Bless rows.

4. **Likely pieces:** The request most likely points at the Skills and spells window, specifically the spell list (the Spells section), and possibly the transcript line for Cure light. The most relevant room is Far Downs (2051). I am fairly sure about the window and the spell list, and less sure about whether the 3D view matters.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Open skills and spells first, then read MUME help: the whole list is shown and help does not replace it.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1793.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: skills_window_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: skills_window_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Retake 2026-12-31

The verifier could not answer from the pictures (tools/verify_tickets.py apply): The whole list stands at the first opening (1-first-opening-kept-list.png) and after a short answer (2-after-short-answer.png), but no picture shows the player's case: MUME's 'help train' text, whose example row is Cure light, had been read. Picture 2 is a one-skill answer that updated bash, not help.
Missing view: the skills window beside the transcript with the 'help train' text and its Cure light example: once opened first and then help read, once help read before the first opening with no kept list; the whole list must show, not Cure light alone
Capture plan: db5bff645919aac5ccb830fb059da90ce769e3ccc1849d9866e832a8c2c00d84
