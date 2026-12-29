---
id: "MAPEDIT.1656"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0e0c4229d7922e579fa03ab9f7627977"
requested_at: "2026-12-29T15:39:27Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Filtering aliases and other rules finds words inside their commands and shows the matching line"}
topic_plan: "self"
fast_check: "client_settings_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "1225ac437d77 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["client_settings_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "1225ac437d77 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1656 — would be great, if search searched over the alias text itself too. cast shield

## Request and captured context

```json
{
  "context": {
    "current_room": "117091",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117091"
  },
  "created_at": "2026-12-29T15:39:27Z",
  "description": "would be great, if search searched over the alias text itself too. cast shield",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 123360,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3444,
        27.85,
        1240.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0e0c4229d7922e579fa03ab9f7627977",
  "rooms": [
    {
      "authored": {
        "centre": [
          241.25,
          -111
        ],
        "frame": "space:bree",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          241,
          -111,
          0.347826093435287
        ]
      },
      "key": "mume:6790524",
      "map_id": "117091",
      "mmapper_cell": [
        241,
        -111,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:39:33.785Z"
  }
}
```

## What the picture shows

**View:** The picture is not a 3D map view. It is a 2D screenshot of the client's Settings window over the game. The camera heading, height and room data in the context do not appear in the image. The game behind the window shows the player, Agronom, in Old East Road (map id 117091), which matches the captured viewed room.

**What is drawn:**
- **Settings dialog (centre):** the Aliases (107) tab is open. The search box reads "shield", the file filter is "All files", and sorting is "By name". "Show overridden" is unticked.
- **Alias list:** five rows from the core file: `par` (get parchment sable), `po`, `sla` and `sta` (get shield backpack), and `smite` (remove shield). The Summary column shows each alias's commands.
- **Right panel:** a "New alias" editor with an empty name field and "Syntax OK · saves to Agronom's rules". Save and Delete buttons sit below.
- **Bug-report box (lower left of dialog):** contains the text "searched over the alias text itself too. cast shield". This is the player's request.
- **Game behind:** transcript of movement and exits in Old East Road, a status bar (394/394 HP), and a hotbar with Kill, Bash, Open, Flee and similar buttons.

**What looks wrong against the request:**
- The request asks that the alias search also match the alias body text. The `par` row is shown under the filter "shield", but neither its name nor its summary ("get parchment sable") contains "shield". So the filter may already match some body text, or the list is stale. This is a guess; the picture cannot confirm it.
- The request's "cast shield" appears only as typed text in the bug-report box. It is not an alias or a game action in this view.

**Also seen:** the "Alias name" field is empty and the editor body shows only line 1 with no commands, so no new alias is being created.

**Which pieces the request points at:** the Aliases tab search field and the alias list filtering (the `par` row). Confidence is moderate; the screenshot shows the search UI, not the code behind it.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Filtering aliases and other rules finds words inside their commands and shows the matching line.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1656.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
