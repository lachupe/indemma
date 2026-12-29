---
id: "MAPEDIT.1673"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d58dc9c626a77b0f72682e035dd4d958"
requested_at: "2026-12-28T17:29:24Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "In Slots & Quick you can edit what a slot runs, choose its icon and set its key"}
topic_plan: "self"
fast_check: "client_settings_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "0fa282de78f0 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["client_settings_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "0fa282de78f0 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1673 — What are all this switch key45454 in the holds section here? Is this part of the global config too?

## Request and captured context

```json
{
  "context": {
    "current_room": "71",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "71"
  },
  "created_at": "2026-12-28T17:29:24Z",
  "description": "What are all this switch key45454 in the holds section here? Is this part of the global config too?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 124690,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 355.8,
      "looking_down_degrees": 43.5,
      "position": [
        -19.61,
        48.5,
        89.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d58dc9c626a77b0f72682e035dd4d958",
  "rooms": [
    {
      "authored": {
        "centre": [
          24.5,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          2,
          2
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          24,
          -37,
          -2
        ]
      },
      "key": "mume:5774663",
      "map_id": "71",
      "mmapper_cell": [
        23,
        -36,
        0
      ],
      "name": "Bundushathur"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T17:29:31.390Z"
  }
}
```

## What the picture shows

**1. View:** The picture is not a map view. A Settings dialog covers most of the screen, with the game client and a dimly lit 3D scene behind it. The camera data gives heading about 356° (north), looking down about 43.5°, at height about 48.5. The viewed and current room is Bundushathur (map id 71), a dwarven tower room. The game text shows exits east and south and an aged dwarf NPC, but the 3D scene behind the dialog is too dark to read.

**2. What is drawn:** The dialog is on the Client Settings page, Slots & Quick tab. Its left column lists Look, Feel, Input, Client and Account sections. The action bar grid shows slot F1 Kill, F3 Bash (highlighted), F5 Open, F6 Close, F7 Unlock and F8 Lock. Slots 2, 4, 9–12, 13–24 and others are empty. The selected editor reads "Slot 3 · bound key: F3". Its fields are:
- Holds: dropdown set to "bash", with a text box also reading "bash"
- Runs: empty command line
- Asks: empty
- Buttons: Clear slot and Set

A quick-actions area below says none are standing. At the bottom are Setup, AI Setup & Convert, Copy / Reset rules and Reload files. A request box is open at the bottom centre with the typed text "...section here? Is this part of the global config too?"

**3. What looks wrong against the request:** The request asks about a "switch key45454" in the Holds section. The picture shows no "key45454". The Holds value is "bash", bound to F3 in slot 3. Nothing in the picture shows a switch key or a global-config marker. The dialog does not say whether these slots are global or per-profile.

Also seen: the request box text is cut off at the start, and the 3D scene behind is too dark to inspect.

**4. Likely target:** The Holds field in the Slot 3 editor (Settings > Client Settings > Slots & Quick) is the most likely piece. I am fairly confident about this section, but not about the "key45454" value, which is not visible. The map room 71 is the viewed room, but I have low confidence that the request concerns its geometry at all.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In Slots & Quick you can edit what a slot runs, choose its icon and set its key.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1673.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
