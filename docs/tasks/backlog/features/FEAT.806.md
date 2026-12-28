---
id: "FEAT.806"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1560"]
owner: "unassigned"
request_id: "9e6e25b17fd037c3183826e141d61bfa"
requested_at: "2026-12-26T22:36:23Z"
verification: {"scenario": "F sends look, Space flees, L is free; guide and keymap agree; a player's binding wins"}
topic_plan: "self"
fast_check: "tests/last_teller_smoke.gd and tests/test_guide_keys.py"
deep_check: "Focused smokes on the rented machine and the landing package's full gate"
implementers: ["914414a1-5de1-4a72-a820-940c596eb156", "HUD: night dropdown, keymap, look key, room info", "hud-keymap"]
landed: "172ea4715d8a 2026-12-27"
review: {"reviewer": "indemma-reviewer subagent", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "172ea4715d", "verdict": "land", "check": ["test_default_bindings.py", "test_guide_keys.py", "last_teller_smoke"], "source": "review subagent's second verdict at 172ea4715d, hud-keymap session", "topic": {}, "recorded_by": "914414a1-5de1-4a72-a820-940c596eb156", "landed": "172ea4715d8a 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.806 — We have to move L look to a different button closer to wasd, so F is the only one we can take instea

## Request and captured context

```json
{
  "context": {
    "current_room": "25",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "25"
  },
  "created_at": "2026-12-26T22:36:23Z",
  "description": "We have to move L look to a different button closer to wasd, so F is the only one we can take instead of L. So flee is on the spacebar.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 117878,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        128,
        14.82,
        77.11
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "9e6e25b17fd037c3183826e141d61bfa",
  "rooms": [
    {
      "authored": {
        "centre": [
          34,
          -38.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          34,
          -39,
          -3
        ]
      },
      "key": "mume:10701253",
      "map_id": "25",
      "mmapper_cell": [
        32,
        -36,
        0
      ],
      "name": "Felak Mahal"
    }
  ],
  "schema_version": 1
}
```

## Acceptance

- F sends look; the spacebar flees as before; L has no shipped binding; Shift+F still escapes.
- The keymap window, the guide pages and pictures and the player guide say the same.
- A key bound in the player's own files still wins.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Independent review 2026-12-27 · 172ea4715d · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 172ea4715d
- verdict: land
- check: test_default_bindings.py, test_guide_keys.py, last_teller_smoke
- source: review subagent's second verdict at 172ea4715d, hud-keymap session
- recorded_by: 914414a1-5de1-4a72-a820-940c596eb156

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
