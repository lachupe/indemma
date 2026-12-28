---
id: "FEAT.805"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1559"]
owner: "unassigned"
request_id: "eb7cf3850554f4cd12c7c5cc8760f0f1"
requested_at: "2026-12-26T22:23:29Z"
verification: {"scenario": "Drawn, Missing and Read lines under Exits show only with Room props info on; off by default, kept per character"}
topic_plan: "self"
fast_check: "tests/room_notes_smoke.gd"
deep_check: "Focused smokes on the rented machine and the landing package's full gate"
implementers: ["914414a1-5de1-4a72-a820-940c596eb156", "HUD: night dropdown, keymap, look key, room info", "hud-keymap"]
landed: "bcd72e96b14e 2026-12-27"
review: {"reviewer": "indemma-reviewer subagent", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "172ea4715d", "verdict": "land", "check": ["room_notes_smoke"], "source": "review subagent's second verdict at 172ea4715d, hud-keymap session", "topic": {}, "recorded_by": "914414a1-5de1-4a72-a820-940c596eb156", "landed": "bcd72e96b14e 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.805 — The stuff below exits, print it only if "room props info" is enabled in room info settings above, di

## Request and captured context

```json
{
  "context": {
    "current_room": "18880",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18880"
  },
  "created_at": "2026-12-26T22:23:29Z",
  "description": "The stuff below exits, print it only if \"room props info\" is enabled in room info settings above, disable per default",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 141838,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        141,
        14.82,
        115.11
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "eb7cf3850554f4cd12c7c5cc8760f0f1",
  "rooms": [
    {
      "authored": {
        "centre": [
          35,
          -40.5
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
          35,
          -41,
          -3
        ]
      },
      "key": "mume:1736322",
      "map_id": "18880",
      "mmapper_cell": [
        33,
        -37,
        0
      ],
      "name": "Deeds and Digging Office"
    }
  ],
  "schema_version": 1
}
```

## Acceptance

- Room info settings has a 'Room props info' box, off by default and kept per character.
- The Drawn, Missing and Read, not drawn lines under Exits show only while it is on.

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
- check: room_notes_smoke
- source: review subagent's second verdict at 172ea4715d, hud-keymap session
- recorded_by: 914414a1-5de1-4a72-a820-940c596eb156

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
