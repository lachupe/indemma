---
id: "FIX.2224"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "f4f9633d-52e8-5090-b45b-3bb6686d665e"
verification: {"test": "collector_smoke: pending"}
topic_plan: "self"
fast_check: "collector_smoke"
deep_check: "tests/test_finds_updates.py on the shipped items"
review: {"reviewer": "indemma-reviewer", "model": "opus", "day": "2026-12-28", "sha": "6dfe65a23457", "verdict": "land", "check": ["test_finds_updates.py"], "source": "review agent, two passes, 2026-12-28", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e"}
implementers: ["f4f9633d-52e8-5090-b45b-3bb6686d665e"]
stage: "handed-over"
branch: "feat/share-choices-1228"
worktree: "mume3d-share-choices"
stage_note: "At 1a1405338f: gate 15 of 16; the one red, window_place_popup_smoke, is main's own (FIX.2253). Coordinator decides."
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "machine": "archalpha", "worktree": "mume3d-share-choices", "branch": "feat/share-choices-1228", "started": "2026-12-28T20:22:24Z"}
---

# FIX.2224 — Examined bulletin boards are kept and sent as items, with the names and headings players wrote
## Goal and scope

The auto-examine files every reply to `examine <object>` word for word in `items.json`, and with consent it goes to the project. Read on 2026-12-28:
a bulletin board's reply holds the headings players wrote and their names; a figure listed among the objects was filed with a
character's name and score; a container's and a corpse's reply holds what lies in it; a clock's the time of day. The consent page
promises that the players somebody met and what is said are never sent.

## Acceptance

- Boards, players (linkless ones too), corpses and containers' contents are never kept or sent as an object's description.
- The project's server refuses, or `tools/finds.py` drops, such entries from older versions.
- The entries of this kind in `data/items/items.json` are removed.
- Chests, wells, fountains and pools keep their own description.

## Validation

- `collector_smoke`: a board, a linkless player, a corpse and a filled chest among the room's objects.

## Independent review 2026-12-28 · 6dfe65a23457 · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-28
- sha: 6dfe65a23457
- verdict: land
- check: test_finds_updates.py
- source: review agent, two passes, 2026-12-28
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e
