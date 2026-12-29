---
id: "MAPEDIT.1659"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fc77e93520539fa9721252ff3a2e63bd"
requested_at: "2026-12-29T15:44:25Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The list of replaced built-in keys under Bindings is now one line, with the details on pointing at it"}
topic_plan: "self"
fast_check: "client_settings_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "8f78d4bfbacb 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["client_settings_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "8f78d4bfbacb 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1659 — What is the wall of text down below for?

## Request and captured context

```json
{
  "context": {
    "current_room": "117094",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117094"
  },
  "created_at": "2026-12-29T15:44:25Z",
  "description": "What is the wall of text down below for?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 148298,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3392,
        26.25,
        1240.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "fc77e93520539fa9721252ff3a2e63bd",
  "rooms": [
    {
      "authored": {
        "centre": [
          238,
          -111
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          238,
          -111,
          0
        ]
      },
      "key": "mume:6681408",
      "map_id": "117094",
      "mmapper_cell": [
        238,
        -111,
        0
      ],
      "name": "West Gate of Bree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:44:36.816Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at about 26 units high, looking north (heading 0) and tilted down about 46 degrees, with a 40-degree field of view. The viewed room is West Gate of Bree (map id 117094), which is also the current room. The 3D scene is mostly hidden behind a Settings window.

**2. What is drawn:**
- **Room header, top left:** "West Gate of Bree" with exit tags N (door), E, S and W (door).
- **Settings window, centre:** a dark panel with tabs (Bindings 184, Aliases, Actions, and so on). Below the binding list is a dense paragraph beginning "Your bindings over the built-in ones: F5: open $door…". It runs about five lines across the lower-middle of the window.
- **Bug report box:** a small popup just under that paragraph containing the typed request.
- **Transcript, left:** chat and combat lines with a `#createticket: mapedit request` line.
- **Bottom right, faint:** "target: —" and "door: n · blackdoor" labels, plus a stats panel.
- **Behind the panel:** dark, mostly unreadable ground. I cannot make out walls, doors or props in the 3D room.

**3. What looks wrong against the request:** The request asks about "the wall of text down below", and the only paragraph of that kind in the picture is the binding summary under the list. It is a UI text block, not a map feature, so nothing in the room itself looks broken. Also seen: the Settings window covers most of the 3D view, so the room geometry cannot be checked from this picture.

**4. Likely target:** The request most likely points at the binding-summary paragraph in the Settings window, which is a UI element rather than part of the map. My confidence is moderate, about 60 percent. The alternative is the room's exits (N and W doors) in the West Gate of Bree, which is less likely given the wording. Neither is a map piece to fix. The request is really a question about what the text is for, which the worker can answer from the picture.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The list of replaced built-in keys under Bindings is now one line, with the details on pointing at it.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1659.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`client_settings_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: client_settings_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: client_settings_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
