---
id: "MAPEDIT.1674"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "08eca2007b52072e297a54e0c35f312b"
requested_at: "2026-12-28T17:30:00Z"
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

# MAPEDIT.1674 — How do I easilly set the command here?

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
  "created_at": "2026-12-28T17:30:00Z",
  "description": "How do I easilly set the command here?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 122744,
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
  "request_id": "08eca2007b52072e297a54e0c35f312b",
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
    "received_at": "2026-12-28T17:30:06.408Z"
  }
}
```

## What the picture shows

**1. View:** This is not a map view. It is a screenshot of the Indemma client's Settings dialog, open on the "Slots & Quick" tab. The dimmed 3D scene behind it shows dark carved stone, consistent with the dwarven halls of Bundushathur (room 71). The camera data in the context does not match anything visible as a map, so I ignore it.

**2. What is drawn:**
- **Left panel:** the player's portrait, HP bar (39/39), and the room text for Bundushathur, with exits "east, south" and an NPC, an aged dwarf.
- **Chat log, lower left:** repeated prompts and a "Bash what or whom?" message after the bash command was sent without a target. It also shows a queued mapedit request and a "sent to the Indemma project" confirmation.
- **Dialog, top:** Settings sidebar with "Client Settings" selected. Action bar slots 1 to 24 are shown as buttons. F1 is Kill, F3 is Bash, F5 is Open, F6 is Close, F7 is Unlock, F8 is Lock. Slot 3 is highlighted.
- **Slot 3 editor:** "Slot 3 · bound key: F3". "Holds:" is a dropdown set to "bash", with a text field also reading "bash". "Runs:" is an empty command-line field with the placeholder "Command line ($0, $1 … for what is asked)". "Asks (e.g. tell:)" is an empty field. Buttons: "Clear slot" and "Set".
- **Quick Actions:** text says none are standing, and it explains #quick LABEL=COMMAND.
- **Bottom:** a "bug report:" box holding the request text, and buttons for Setup, AI Setup & Convert, Copy/Reset rules, and Reload files.

**3. What looks wrong against the request:** The request asks how to set the command for this slot. Slot 3 has "Holds: bash" but the "Runs:" field is empty. Nothing is wrong with the UI itself; the command is simply not yet filled in. Also seen: the "Runs" field is the place for the command, and "Set" applies it.

**4. Captured pieces:** The request most likely points at the Slot 3 editor in the Slots & Quick tab, with "Runs:" as the empty field. The related room is Bundushathur, map id 71 (the current and viewed room). I am fairly confident about the Slot 3 editor, since it is open and the question matches it. No map edit is needed for this request; the mapedit text in the chat log is a separate, unrelated queued item.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In Slots & Quick you can edit what a slot runs, choose its icon and set its key.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1674.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
