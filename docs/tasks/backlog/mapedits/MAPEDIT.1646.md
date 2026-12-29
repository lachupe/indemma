---
id: "MAPEDIT.1646"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "93c2a39b6bea7bda00adb52cc8afa223"
requested_at: "2026-12-29T15:24:12Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "In Slots & Quick you can edit what a slot runs, choose its icon and set its key"}
topic_plan: "self"
fast_check: "bottom_bars_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "11cf9f228319 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["bottom_bars_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "11cf9f228319 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1646 — the action bar does not fit anymore, why? And the icons are gone?

## Request and captured context

```json
{
  "context": {
    "current_room": "111078",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111078"
  },
  "created_at": "2026-12-29T15:24:12Z",
  "description": "the action bar does not fit anymore, why? And the icons are gone?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 160390,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        -435,
        26.25,
        1256.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "93c2a39b6bea7bda00adb52cc8afa223",
  "rooms": [
    {
      "authored": {
        "centre": [
          -1,
          -112
        ],
        "frame": "space:halls-of-awaiting",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:halls-of-awaiting",
        "position": [
          -1,
          -112,
          0
        ]
      },
      "key": "mume:6133032",
      "map_id": "111078",
      "mmapper_cell": [
        -1,
        -112,
        0
      ],
      "name": "The Silver Pool"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:24:20.049Z"
  }
}
```

## What the picture shows

**View:** The camera looks south-to-north, heading 0 (north up), tilted down about 46° from height 26.25, with a 40° field of view. It looks down at the player in the room The Silver Pool (map id 111078), which is the viewed and current room. The 3D view shows the room floor, but the request concerns the UI overlay.

**What is drawn:**
- **Room, centre of view:** a large cracked grey stone floor with a dark circular pit containing green foliage, top left of the floor. Pale stone walls enclose it, with a raised wall edge at the top and a sloping section at the left. Grey-green ground lies beyond the walls.
- **Player:** a small figure in the middle-lower floor, with a cyan selection ring at its feet.
- **Overlay (UI):** a text panel top left (room name, description, "Exits: west"), a chat log bottom left, and a bug-report input box at centre-bottom reading "oes not fit anymore, why? And the icons are gone?".
- **Action bar, bottom centre:** the top row has text-labelled buttons Kill F1, Bash F2, Bash target F3, Bash dis F4, Open F5, Close F6, Unlock F7, Lock F8, then four icon buttons at F9, F10, F11 and F12 (blue, red heart, shield, and a helmet-like icon). Below, a second row holds "Flee (keypad 0)" and an empty, unlabelled slot.

**What looks wrong against the request:**
- The action bar is a single long row that reaches roughly x 617–1300 px, and the second row wraps below it. That matches "does not fit anymore": the bar seems to overflow or wrap rather than fit one line.
- The icons: in this capture, the F9–F12 slots do show artwork, so "the icons are gone" may refer to other slots, or to a state the frame does not show. The empty slot beside Flee has no icon.
- **Also seen:** the bug-report box sits just above the bar and partly covers the chat area, but does not hide any buttons. The minimap and status icons top right look intact.

**Likely target:** the request concerns the client UI (action bar layout and icons), not the map. The room The Silver Pool (111078) is only the viewed context, so it is probably not the subject. I am fairly confident (about 70%) the issue is the action bar, and unsure which icons are missing.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In Slots & Quick you can edit what a slot runs, choose its icon and set its key.
- Buttons past the twelve action cells stay on the same line when there is room.
- A wide Log no longer pushes the last action button onto a second line.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1646.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`bottom_bars_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: bottom_bars_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: bottom_bars_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
