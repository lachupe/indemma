---
id: "FIX.1611"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "no cut of an escaped character shows the account name"}
topic_plan: "self"
fast_check: "inspector_smoke"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing"]
stage: "in-progress"
branch: "fix/1611-wire-name-cut-1224"
worktree: "mume3d-bf-1611"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1611", "branch": "fix/1611-wire-name-cut-1224", "started": "2026-12-24T09:58:44Z"}
---

# FIX.1611 — An escaped character cut right before the account name lets the live flow show the name, and an emptied piece logs an engine error on save
## Goal and scope

Found by the independent review and the landing gate of FEAT.744 on 2026-12-23. Both are rare and neither loses a byte.

1. `WireBytes.begun()` holds back an unfinished colour code only when it starts with a real ESC byte. A read that ends inside a JSON escape
   right before the account name (`\\` then `nAnna`, or `\\u001b[3` then `2mAnna`) lets `flow mume`, `story` and `#inspect wire` show the name.
   A saved moment masks it. The pass phrase is not affected. Hold a trailing backslash and an open `[digits;` too.
2. `WireBytes.masked_entry()` encodes a piece that masking emptied (a secret over three stored pieces), and the engine prints
   `Condition "ret.is_empty()" is true` from `raw_to_base64`. The saved file is right. Write "" for an empty piece.

Fact and owner: client.inspector, `src/runtime/app/game_hands.gd:GameHands`

## Acceptance

- Both texts of point 1 are in `cuts_hide_nothing()` and show no name at any cut.
- `inspector_smoke` prints no engine error when it saves.

## Validation

- `tests/inspector_smoke.gd`
