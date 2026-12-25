---
id: "FIX.1301"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"test": "tests/test_hand_receipts_baked.py passes on the new bake: every climb line and every space room's elevation line has one final receipt"}
topic_plan: "self"
fast_check: "tests/test_hand_receipts.py"
deep_check: "tests/test_hand_receipts_baked.py after a bake"
stage: "in-progress"
branch: "fix/1301-climb-receipts-1224"
worktree: "mume3d-refix-g"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-g", "branch": "fix/1301-climb-receipts-1224", "started": "2026-12-24T18:25:27Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "41873ffb5c", "verdict": "land", "check": ["test_hand_field_answers.py"], "source": "storage/verify-queue/review-repaired-1225.md", "held_by": ["indemma-reviewer-1225"], "answers": "climb added to RECEIPT_FIELDS; open_fields_max 53 to 52", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
---

# FIX.1301 — The Godot layout answers the elevation lines of rooms in spaces: found.gd's hand section merged into the receipt book (FIX.832 child 8)
## Goal and scope

Request: FIX.832 (P0, Fable H2 2026-12-03): "every hand row (file, id or room key, field) ends each bake with exactly one receipt: taken | moved (why) | waiting (the frame it names) | dropped (the user's words); never absent, never ignored". Split from FIX.832 on 2026-12-20 (its 2026-12-17 state note: "a worker should take one field family per branch").
Outcome: the 594 `waiting` elevation lines of rooms in spaces (story_clues(): the layout's frame lifts them) get their final answer from the Godot layout (found.gd's `hand` section of its record, merged into the book by bake/inputs/hand_receipts.py), so `waiting` names a frame that then answers.
Also here since 2026-12-21 (from FIX.1297, decided by Big Stabilization's adviser): the room field `climb` (7 lines of layout_hand.json). Its raised pairs are solved in bake/layout_py/space_elevation.py with the same elevation groups, and the layout step 8w reads leaves those groups out. ROOM_FIELD_ANSWERS holds `climb` as open, naming this ticket. FIX.1297 answers the other seven way fields.
Depends on: none (FIX.1294 helps).
Constraints: ADR 0216 (a hand-chosen model is never dropped by a rule); Fable's plan in FIX.832 (one writer: bake/inputs/hand_receipts.py note(); every reader of a hand row calls note() where it uses the row; never `ignored`).

Fact and owner: hand.receipt, owner bake/inputs/hand_receipts.py:note (docs/contracts/facts.json).

## Acceptance

- After the bake no elevation receipt is `waiting` for the layout's frame.
- After the bake every `climb` line has exactly one receipt: `taken` where its pair stands at the rise the line asks, else `moved` with the rise that stands.

## Validation

tests/test_hand_receipts_baked.py; a found.gd unit smoke of the hand section.

## Decisions and evidence

Parent: FIX.832. Split 2026-12-20 by the FIX.832 session.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-24

Branch fix/1301-climb-receipts-1224 @ 6c7f566603, pushed, on top of the unlanded fix/1296-look-receipts-1224. The brief's found.gd hand section is stale: the elevation solve is bake/layout_py/space_elevation.py. It now keeps land.hand_stands (per room: the lift applied, the climb pair's standing rise); step 8w answers climb lines and the elevation lines the story leaves waiting (bake/ways/frame_receipts.py). UNRUN: everything (no tests, gate, bake; arch closed). Steps woken: 3l, 8s, 8w, 8 and their readers. Outputs that change: the layout/land piece and final layout gain hand_stands; hand_receipts.json climb and space elevation receipts. Unverified: whether the vertical seat moves floors after the solve, so a receipt states the solve's rise, not the final one. tests/hand_field_answers_ratchet.json not lowered (siblings share it). Ticket route set by me to let pickup run (verify, fast, deep).

## Independent review 2026-12-25 · e3c8ddc35b · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: e3c8ddc35b
- verdict: hold
- check: test_hand_field_answers.py
- source: storage/verify-queue/review-repaired-1225.md
- holders: indemma-reviewer-1225
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-25 · 41873ffb5c · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 41873ffb5c
- verdict: land
- check: test_hand_field_answers.py
- source: storage/verify-queue/review-repaired-1225.md
- held_by: indemma-reviewer-1225
- answers: climb added to RECEIPT_FIELDS; open_fields_max 53 to 52
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec
