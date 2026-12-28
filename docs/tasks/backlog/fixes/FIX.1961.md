---
id: "FIX.1961"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1540"]
owner: "unassigned"
request_id: "4317e8109c829cfd7e25f912280c0309"
requested_at: "2026-12-26T11:37:20Z"
verification: {"scenario": "The list opened by the Night, Weather and Ground buttons stands at its button"}
topic_plan: "self"
fast_check: "tests/offline_world_smoke.gd"
deep_check: "Focused smokes on the rented machine and the landing package's full gate"
implementers: ["914414a1-5de1-4a72-a820-940c596eb156", "HUD: night dropdown, keymap, look key, room info", "hud-keymap"]
landed: "bcd72e96b14e 2026-12-27"
review: {"reviewer": "indemma-reviewer subagent", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "172ea4715d", "verdict": "land", "check": ["offline_world_smoke"], "source": "review subagent's second verdict at 172ea4715d, hud-keymap session", "topic": {}, "recorded_by": "914414a1-5de1-4a72-a820-940c596eb156", "landed": "bcd72e96b14e 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1961 — the drop down for night button appears on the left side of the screen

## Request and captured context

```json
{
  "context": {
    "current_room": "106",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106"
  },
  "created_at": "2026-12-26T11:37:20Z",
  "description": "the drop down for night button appears on the left side of the screen",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 110990,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 19.9,
      "looking_down_degrees": 29.8,
      "position": [
        270.22,
        43.95,
        337.24
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "4317e8109c829cfd7e25f912280c0309",
  "rooms": [
    {
      "authored": {
        "centre": [
          44,
          -53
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
          44,
          -53,
          2.88722825050354
        ]
      },
      "key": "mume:2396368",
      "map_id": "106",
      "mmapper_cell": [
        44,
        -53,
        0
      ],
      "name": "Rolling Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T11:37:32.588Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about (270, 44, 337) in the display frame, heading about 20° (north-northeast, north is up), looking down about 30° with a 40° field of view. The viewed room is Rolling Trail (map id 106), and the player stands in it. The view is a night-time grassy plain with a dark trail, a small lit figure with a teal ring in the centre, and distant trees and a ruined structure on the right.

**What is drawn:** The 3D scene is dark ground in greens and browns, with pale dirt trails running diagonally and tall grass and bushes near the camera. There are no walls, doors or stairs close by. The overlay is the UI, not the scene:
- Top-left: the character panel, Rolling Trail's name, description and exits (north, east, south, west).
- Top-right: a minimap with a compass, a flag/bug button and a time label "01:24 · Night" below it.
- Below the minimap, at about x 1630–1690, y 420–450 on the right half of the screen: a "Night" dropdown, then "Cloudy" and "Dry" dropdowns, a pause button and a small landscape thumbnail.
- Bottom: a console log and command bar, and a row of action buttons.

**What looks wrong against the request:** The request says the Night dropdown appears on the left side of the screen. In the picture it is on the right side, under the minimap, to the left of the Cloudy and Dry dropdowns. The request does not say where it should go, so the intended position is unclear. If the request means the dropdown should be on the left, that is the change to make.

**Also seen:** The minimap sits over the top-right corner and partly covers the map edge. No other gaps or broken pieces are visible.

**Likely target:** The request concerns the UI dropdown, not a map room. Room 106 is the viewed and current room, so it is the most likely context, but I am not confident that the room itself is the problem (low confidence). The relevant piece is the time/weather control group on the right side of the screen.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The list opened by the Time of day, Weather and Ground buttons stands at its button, inside the screen.
- The cause: the list is a submenu of the World menu, and WindowPlace.menu_at() measured the space in that hidden parent menu instead of the screen.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1540.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · 172ea4715d · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 172ea4715d
- verdict: land
- check: offline_world_smoke
- source: review subagent's second verdict at 172ea4715d, hud-keymap session
- recorded_by: 914414a1-5de1-4a72-a820-940c596eb156

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
