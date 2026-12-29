---
id: "MAPEDIT.1662"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "74127d743f2e13324f764168edd950a9"
requested_at: "2026-12-28T17:17:02Z"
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

# MAPEDIT.1662 — weather tab does not work, there are options, we need buttons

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
  "created_at": "2026-12-28T17:17:02Z",
  "description": "weather tab does not work, there are options, we need buttons",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 106696,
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
  "request_id": "74127d743f2e13324f764168edd950a9",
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
    "received_at": "2026-12-28T17:17:08.248Z"
  }
}
```

## What the picture shows

**View**
The screenshot is mostly a UI panel, not a map view. A dim, blurred 3D cave scene fills the background. The camera data in the context (heading 306.6°, north-west-ish; looking down 8.7°; fov 72) describes that background, but it is hard to read from the picture. The viewed room is Kizdin Crafts (map id 69).

**What is drawn**
- **Global Reader window** (centre, dark panel): top tabs News (7), Justice, FAQ, Help, and "Viewed & Maps" (outlined, active). Second row: Map, World map, Darkness, Weather (active, outlined), World weather, War, Conquerors.
- **Left list:** "1 saved" with a green-highlighted entry "Weather".
- **Right content:** title "Weather", subtitle "Viewed · terminal". Buttons: Mono (outlined), Aa, Find, Copy, and up and down arrows. Text reads: "You have to specify the type of weather information you want. You can choose between **fog**, **global**, and **local**." The three option words are orange, plain text, not buttons.
- **Bottom centre:** a "bug report:" input box containing the text "...oes not work, there are options, we need buttons", scrolled so the start is cut off, with an × button.
- **Background 3D:** a cave-like interior with stone surfaces. Top-left shows the Bimadur character panel and the Kizdin Crafts room text (exits: west, down). The chat log at bottom-left shows the same weather message.

**What looks wrong against the request**
- **Weather tab, main text area:** the three options fog, global and local are shown only as orange words in a sentence. The request asks for buttons, so they should be clickable buttons in place of the text instruction.

**Also seen**
- The Refresh button at top right looks dimmed.
- The bug-report text field is scrolled, so its start is hidden.
- The 3D background is dark and blurred, with no visible room walls or exits of note.

**Which captured pieces**
- The request points at the Global Reader's Weather tab (Viewed & Maps). No captured room is the subject. Room 69, Kizdin Crafts, is only the current and viewed room behind the panel. Confidence in the room link: low. Confidence the issue is the Weather tab UI: high.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The news and help window keeps its tabs on one line when there is room, and has a Fog button for the weather.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1662.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
