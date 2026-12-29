---
id: "MAPEDIT.1665"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5fa95a1f56e5f234a5cd13bcb905b3dd"
requested_at: "2026-12-28T17:19:26Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The Who and Where window is bigger, shows whois beside the list, and no longer keeps an old whois around"}
topic_plan: "self"
fast_check: "info_window_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "567fd7516428 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["info_window_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "567fd7516428 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1665 — After reopening whois of the previous person is still stored in the lower part of the window. The ac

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
  "created_at": "2026-12-28T17:19:26Z",
  "description": "After reopening whois of the previous person is still stored in the lower part of the window. The actual data section is too small.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 136812,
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
  "request_id": "5fa95a1f56e5f234a5cd13bcb905b3dd",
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
    "received_at": "2026-12-28T17:19:32.663Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside Kizdin Crafts (map id 69), in the Dwarven Halls of the Blue Mountains. It looks northwest (heading about 307°) and tilts about 9° down, at roughly eye height, with a 72° field of view. The player is in room 69 and looks at its east-west corridor walls.

**What is drawn:**
- **Left (west/near):** a dark arch of stone blocks, with an open cavern beyond it.
- **Centre and right (north/east):** large sandstone block walls, a pale stone floor, and a stepped threshold at lower right.
- **Ground:** grey-brown flagstones, sloping slightly in the corridor.
- **Overlay:** the Field Intel window sits lower centre, with tabs (Who, Where, Whois, Quests, Achievements, Track, Locate, Scout, Custom), a Refresh button and a player list (Grídófin, Skordo, Woden, Bimbadur, Curve) with Tell and Whois buttons. A small "bug report" popup overlaps its lower right corner. A minimap is at top right.

**What looks wrong against the request:**
- In the Field Intel window, below the player list (about y 940–1000, inside the window's lower half), the Whois output for the previous person remains: "Applefell the Man, Ring-maker / Man / wnswenswwnnwen". Reopening Whois should clear it, but it does not.
- The data section where this text sits is too short to show the full Whois result. The request says it should be larger.
- Also seen: the bug report popup covers part of the list and the Whois area. A scrollbar stub sits at the right edge of the list (about x 920).

**Likely target:** The Field Intel window's Whois data area, not the 3D map. Room 69 (Kizdin Crafts) is only the setting. Confidence is high for the window and moderate for the stale-text cause, since the screenshot cannot show how the text is stored.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Who and Where window is bigger, shows whois beside the list, and no longer keeps an old whois around.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1665.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`info_window_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: info_window_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: info_window_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
