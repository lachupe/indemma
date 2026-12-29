---
id: "MAPEDIT.1672"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "477be4b1bc74f2be92a25ae0993bc266"
requested_at: "2026-12-28T17:25:58Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Opening the stat details now fetches every ability set and your training choices"}
topic_plan: "self"
fast_check: "character_sheet_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "4aca4278ac40 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["character_sheet_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "4aca4278ac40 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1672 — We should fetch all additional stats and train status on press of details button

## Request and captured context

```json
{
  "context": {
    "current_room": "70",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "70"
  },
  "created_at": "2026-12-28T17:25:58Z",
  "description": "We should fetch all additional stats and train status on press of details button",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 134792,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 83.4,
      "looking_down_degrees": 0.3,
      "position": [
        8,
        -8.06,
        3
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "477be4b1bc74f2be92a25ae0993bc266",
  "rooms": [
    {
      "authored": {
        "centre": [
          26.5,
          -35
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          2,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          26,
          -35,
          -2
        ]
      },
      "key": "mume:3376163",
      "map_id": "70",
      "mmapper_cell": [
        24,
        -35,
        0
      ],
      "name": "Locksmith's Shop"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T17:26:04.657Z"
  }
}
```

## What the picture shows

1. **View:** The screenshot is the Indemma client UI, not a map view. A 3D scene is visible behind the panels. The camera heading is about 83° (roughly east), nearly level (0.3° down), with a 72° field of view. The player, Bimbadur, stands in Locksmith's Shop (map id 70, the only captured room), which the chat log and room text confirm. The context's camera position does not clearly sit inside that room, so the viewpoint is a guess.

2. **What is drawn:**
   - **Overlay:** A large "Character" window covers the centre and right. It shows Bimbadur, a level 1 Dwarf, with STR 18, INT 14, WIS 10, DEX 13, CON 19, WIL 17 and PER 11.
   - **Stat details:** A "Stat Details · Unmodified / Unaffected / Reference" table has three rows (Unmodified, Unaffected, Reference) and seven columns (STR to PER). Every cell shows a dash, so no values are loaded. A highlighted details button sits beside the stats with the tooltip "Hide stat details", so the panel is open but empty.
   - **Other panels:** Progress (experience 361 of 1,000), time played, alignment, carried weight, combat and vitals (hunger and thirst), languages, and effects. None of these shows a train status.
   - **Bug report box:** A yellow text field near the centre-bottom holds the typed text "...l stats and train status on press of details button".
   - **3D background:** Mostly hidden. The visible strip on the left shows a grey stone wall, and the bottom-right shows dark ground. No clear room geometry is readable.
   - **Chat log:** Lower-left, with routine messages and "picture of mapedit request ... sent" from the client.

3. **What looks wrong against the request:**
   - The stat details table (Unmodified, Unaffected, Reference rows) shows only dashes. The request asks for all additional stats to be fetched on pressing the details button, so these cells should hold values.
   - No train status appears anywhere in the Character window. The request expects it to be fetched too.
   - Also seen: the bug report box is still open with the typed text, and the 3D scene is almost fully covered, so no room geometry can be checked.

4. **Captured pieces:** The request points at the Character window's details feature, not at map geometry. Locksmith's Shop (map id 70) is the room the player is in, but it is only context. I am fairly confident (about 80%) that no map piece needs changing.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Opening the stat details now fetches every ability set and your training choices.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1672.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`character_sheet_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: character_sheet_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: character_sheet_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
