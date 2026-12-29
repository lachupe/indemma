---
id: "MAPEDIT.1661"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c00c65ad913b0177ab04614ad3ec64a6"
requested_at: "2026-12-28T17:16:35Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The news and help window keeps its tabs on one line when there is room, and has a Fog button for the weather"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "d452557f523e 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["wave4_dialogs_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "d452557f523e 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1661 — sized like this the tabs could be in one line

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
  "created_at": "2026-12-28T17:16:35Z",
  "description": "sized like this the tabs could be in one line",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 98456,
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
  "request_id": "c00c65ad913b0177ab04614ad3ec64a6",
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
    "received_at": "2026-12-28T17:16:41.520Z"
  }
}
```

## What the picture shows

1. **View:** This is a flat 2D screenshot of the client's "Global Reader" window, not a 3D view. The camera data in the context (heading 306.6°, looking down 8.7°) does not apply to this picture. The player's room is Kizdin Crafts (map 69), shown as text in the top-left panel, with exits west and down. The window's "Viewed & Maps" list is empty ("No entries in Viewed & Maps yet"), so the picture does not confirm that room 69 is being viewed.

2. **What is drawn:**
   - A dark-green-bordered window spanning most of the screen, titled "Global Reader", with a "Refresh" button and an "×" close button at top right.
   - **Top tab row:** "News (7)", "Justice", "FAQ", "Help", and "Viewed & Maps" (outlined as selected). These are rounded, dark buttons.
   - **Second tab row, directly below:** "Map", "World map", "Darkness", "Weather", "World weather", "War", "Conquerors".
   - Left column text "No opened items yet". Right pane has a header and a toolbar with "Mono", "Aa", "Find" (highlighted, with tooltip "Search inside the open article"), "Copy", and up/down arrows.
   - A bug-report box near the bottom with the typed text "sized like this the tabs could be in one line".

3. **What looks wrong against the request:** The request is to put the tabs in one line. The two tab rows are the problem: the top row holds five tabs, and the second row ("Map" through "Conquerors") sits on its own line beneath it. Both rows should merge into one line, which at this window width looks like it would need the tabs to shrink or wrap less. Also seen: nothing else looks broken; no overlapping or missing pieces are visible.

4. **Which pieces the request points at:** The Global Reader tab bars (both rows), with high confidence. The request text is typed into the bug-report field, so the picture does not show the request's target beyond this window. Room 69 (Kizdin Crafts) is only the current/viewed room from the context, not something the picture shows as the subject of the request.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The news and help window keeps its tabs on one line when there is room, and has a Fog button for the weather.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1661.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`wave4_dialogs_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: wave4_dialogs_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: wave4_dialogs_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
