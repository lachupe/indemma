---
id: "FIX.1962"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1558"]
owner: "HUD: night dropdown, keymap, look key, room info"
request_id: "cc6e22ef062b6f5321a0c26030e39502"
requested_at: "2026-12-26T22:33:37Z"
verification: {"scenario": "A keymap key that opens a prompt shows what is asked, never ask"}
topic_plan: "self"
fast_check: "tests/keymap smoke"
deep_check: "Focused smokes on the rented machine and the landing package's full gate"
review: {"reviewer": "indemma-reviewer subagent", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "172ea4715d", "verdict": "land", "check": ["keymap_overlay_smoke", "client_bindings_smoke"], "source": "review subagent's second verdict at 172ea4715d, hud-keymap session", "topic": {}, "recorded_by": "914414a1-5de1-4a72-a820-940c596eb156"}
implementers: ["914414a1-5de1-4a72-a820-940c596eb156", "HUD: night dropdown, keymap, look key, room info", "hud-keymap"]
stage: "handed-over"
branch: "claude/feat-hud-keymap-1540-8b0e1c@88ebff51a0"
worktree: "feat-hud-keymap-1540-8b0e1c"
stage_note: "main merged in, replaces 172ea4715d"
assignment: {"session": "914414a1-5de1-4a72-a820-940c596eb156", "name": "HUD: night dropdown, keymap, look key, room info", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "feat-hud-keymap-1540-8b0e1c", "branch": "claude/feat-hud-keymap-1540-8b0e1c@88ebff51a0", "started": "2026-12-27T08:24:49Z"}
---

# FIX.1962 — in keymap, do not show "ask" for prompting commands, put the actual meaning behind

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
  "created_at": "2026-12-26T22:33:37Z",
  "description": "in keymap, do not show \"ask\" for prompting commands, put the actual meaning behind",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "request_id": "cc6e22ef062b6f5321a0c26030e39502",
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

- A keymap key that opens a prompt shows what the prompt is for (tell, reply, gtell, narrate, target, door, wimpy), never 'ask'.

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
- check: keymap_overlay_smoke, client_bindings_smoke
- source: review subagent's second verdict at 172ea4715d, hud-keymap session
- recorded_by: 914414a1-5de1-4a72-a820-940c596eb156
