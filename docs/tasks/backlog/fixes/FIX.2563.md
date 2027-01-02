---
id: "FIX.2563"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixes"
verification: {"test": "selection_target_smoke: Y and a name select that figure"}
topic_plan: "self"
fast_check: "tests/selection_target_smoke.gd"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer a2cc5f196b7227df2 (independent, read only)", "model": "opus", "day": "2027-01-02", "sha": "4dae25bd26be", "verdict": "land", "check": ["selection_target_smoke", "last_teller_smoke", "test_default_bindings.py"], "source": "storage/topics/bugfixes-session-0102/review.md", "topic": {}, "recorded_by": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"}
implementers: ["Bugfixes", "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"]
stage: "handed-over"
branch: "fix/death-and-unlisted-0102@b1ecfca5c729f3eeff51e749abeb1d5a5b36d038"
worktree: "mume3d-bf-session-0102"
stage_note: "ready for coordinator, no bake"
assignment: {"session": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f", "name": "Bugfixes", "machine": "archalpha", "worktree": "mume3d-bf-session-0102", "branch": "fix/death-and-unlisted-0102@b1ecfca5c729f3eeff51e749abeb1d5a5b36d038", "started": "2027-01-02T17:06:22Z"}
---

# FIX.2563 — The target key (Y) writes only $target and sets no target
## Goal and scope

Request: the user, 2027-01-02, in chat: "Bind for setting target did not set one, it probably sets wrong variable"
Outcome: the target key and a name give the game's target, the one the target frame, Tab and the fight buttons use.

## Acceptance

- Y, the name of someone in the room, Enter: that figure is the target and `$target` is its word.
- A name nobody in the room answers to: `$target` is that word until the target changes, in a fight too, and the transcript says so.
- Enter on the word as it stands changes nothing.

## Validation

selection_target_smoke, last_teller_smoke, test_default_bindings.py

## Facts found 2027-01-02

- Y was `#prompt -value=$target target: #var target=$0`: it wrote only the variable `$target`; TargetState was never told.
- Now `#target $0`. `#target WORD` with nobody here by that word sets `$target` alone and leaves the pick (review finding T1: dropping it let the opponent take the word's place).
- The session log holds no client commands, so the press itself cannot be seen there.

## The door key checked 2027-01-02

The user asked whether the door key sets the right variable. It does: X is '#prompt -value=$door door: #var door=$0'; the open and close keys (Ctrl/Alt+Keypad 5), slots F5-F8, the door row (DoorRow.explicit_word) and the selection all read $door. $door stays when the player changes rooms until Shift+X or another door; that is the recorded behaviour and was not changed. selection_target_smoke now proves it from the key to the sent line.

## Low finding of the review, left open 2027-01-02

T8: the pick is known by a label or is a thing, $target holds another typed word: typing the pick's own word again changes nothing and says nothing. Names and 2.wolf are not affected. No test covers it.

## Independent review 2027-01-02 · 89c02d134e34 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 89c02d134e34
- verdict: land
- check: selection_target_smoke, last_teller_smoke, test_default_bindings.py
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f

## Independent review 2027-01-02 · 4dae25bd26be · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 4dae25bd26be
- verdict: land
- check: selection_target_smoke, last_teller_smoke, test_default_bindings.py
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f
