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
implementers: ["Bugfixes", "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"]
stage: "in-progress"
branch: "fix/death-and-unlisted-0102"
worktree: "mume3d-bf-session-0102"
assignment: {"session": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f", "name": "Bugfixes", "machine": "archalpha", "worktree": "mume3d-bf-session-0102", "branch": "fix/death-and-unlisted-0102", "started": "2027-01-02T12:33:27Z"}
---

# FIX.2563 — The target key (Y) writes only $target and sets no target
## Goal and scope

Request: the user, 2027-01-02, in chat: "Bind for setting target did not set one, it probably sets wrong variable"
Outcome: the target key and a name give the game's target, the one the target frame, Tab and the fight buttons use.

## Acceptance

- Y, the name of someone in the room, Enter: that figure is the target and `$target` is its word.
- A name nobody in the room answers to: no old target stays, `$target` keeps the word and the transcript says so.
- Enter on the word as it stands changes nothing.

## Validation

selection_target_smoke, last_teller_smoke, test_default_bindings.py

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Facts found 2027-01-02

- Y was `#prompt -value=$target target: #var target=$0`: it wrote only the variable `$target`; TargetState was never told.
- Now `#target $0`. `#target WORD` with nobody here by that word drops the old pick and keeps the word in `$target`.
- The session log holds no client commands, so the press itself cannot be seen there.

## The door key checked 2027-01-02

The user asked whether the door key sets the right variable. It does: X is '#prompt -value=$door door: #var door=$0'; the open and close keys (Ctrl/Alt+Keypad 5), slots F5-F8, the door row (DoorRow.explicit_word) and the selection all read $door. $door stays when the player changes rooms until Shift+X or another door; that is the recorded behaviour and was not changed. selection_target_smoke now proves it from the key to the sent line.
