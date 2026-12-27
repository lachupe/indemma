---
id: "FIX.1967"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1548"]
owner: "Get all, chest place, Halls of Mandos name"
request_id: "ed60b6cccd3e0d87d4e01934f976c6f1"
requested_at: "2026-12-26T21:48:37Z"
verification: {"scenario": "A room's container stands at the same place on every visit"}
topic_plan: "self"
fast_check: "containers_smoke"
deep_check: "landing gate"
stage: "handed-over"
branch: "claude/fix-loot-rooms-1543-1548-1554-106ac8"
worktree: "fix-loot-rooms-1543-1548-1554-106ac8"
assignment: {"session": "f2703e80-d10d-4b01-b61e-cb81c4bd91d0", "name": "Get all, chest place, Halls of Mandos name", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-loot-rooms-1543-1548-1554-106ac8", "branch": "claude/fix-loot-rooms-1543-1548-1554-106ac8", "started": "2026-12-26T23:31:59Z"}
implementers: ["Get all, chest place, Halls of Mandos name", "f2703e80-d10d-4b01-b61e-cb81c4bd91d0", "local_loot", "loot and room data"]
review: {"reviewer": "indemma-reviewer (fresh subagent)", "model": "opus", "day": "2026-12-27", "sha": "632b390be843", "verdict": "land", "check": ["containers_smoke"], "source": "review of the merge of main c7a5ea6b09, 12-27", "topic": {}, "recorded_by": "f2703e80-d10d-4b01-b61e-cb81c4bd91d0"}
---

# FIX.1967 — crate or checst in a room does not remember its place

## Request and captured context

```json
{
  "context": {
    "current_room": "123242",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123242"
  },
  "created_at": "2026-12-26T21:48:37Z",
  "description": "crate or checst in a room does not remember its place",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "request_id": "ed60b6cccd3e0d87d4e01934f976c6f1",
  "rooms": [
    {
      "authored": {
        "centre": [
          108,
          -50
        ],
        "frame": "space:the-tower-hills",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-tower-hills",
        "position": [
          108,
          -50,
          0
        ]
      },
      "key": "mume:10112450",
      "map_id": "123242",
      "mmapper_cell": [
        108,
        -50,
        0
      ],
      "name": "Goat Paddock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:48:45.620Z"
  }
}
```

## Acceptance

- A container shown for a room stands at the same place on every visit, whatever side the player came from and whatever way the view looks.
- A newly dropped bag or corpse does not move the room's furniture container.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Independent review 2026-12-27 · 4997c0b4e4d4 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4997c0b4e4d4
- verdict: land
- check: containers_smoke
- source: subagent adb9582ba45e81021 final report, 2026-12-27
- recorded_by: f2703e80-d10d-4b01-b61e-cb81c4bd91d0

## Independent review 2026-12-27 · 4d0372c54d7f · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4d0372c54d7f
- verdict: land
- check: containers_smoke
- source: subagent adb9582ba45e81021 report at this SHA, 2026-12-27
- recorded_by: f2703e80-d10d-4b01-b61e-cb81c4bd91d0

## Independent review 2026-12-27 · 632b390be843 · indemma-reviewer (fresh subagent)

- reviewer: indemma-reviewer (fresh subagent)
- model: opus
- day: 2026-12-27
- sha: 632b390be843
- verdict: land
- check: containers_smoke
- source: review of the merge of main c7a5ea6b09, 12-27
- recorded_by: f2703e80-d10d-4b01-b61e-cb81c4bd91d0
