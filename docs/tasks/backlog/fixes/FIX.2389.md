---
id: "FIX.2389"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "found, the door is open to the eye from both sides; unfound, the wall is whole"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "0f2994458066 2026-12-30"
landed_work: "a637e7c5743d"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "951605691fa0", "verdict": "land", "check": ["tower_found_doors_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-188.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "0f2994458066 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2389 — A found hidden door in a tower wall stays covered by the tower's stone
## Goal and scope

Request: read from code and data on 2026-12-30 while working on MAPEDIT.1642, not reported by a player.
Outcome: a hidden door in a tower's wall that the player has found stands open to the eye from both sides; before that the wall stays whole and gives nothing away.
Depends on: nothing.
Constraints: ADR 0504 (hidden ways are never given away); the bake decides a door's look, the game only its state.

## Acceptance

- Once found, the door between 5581 and 5588 is seen from both rooms, not covered by the tower's wall.
- Before it is found, the wall is whole from both rooms and nothing marks the place.
- The other hidden side faces of tower rooms (25 counted) are each checked and listed.

Capture rooms: 5581 5588

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Note 2026-12-30

Read from code and data, not yet seen in a picture. tools/house_lab/tower_bodies.py doors_of leaves hidden ways out, so the tower's wall is laid whole over a hidden door, and no client code cuts a tower row once the way is found. Example: 5581 south / 5588 north (Last Bridge fortress), the same on main before MAPEDIT.1642: the gate frame sticks out about 0.4 m into the court, the leaf sits inside the wall, and from 5588 the wall covers it. 25 hidden side faces of tower rooms fall under this rule; each wall is still to be checked. Wanted: once found, the wall is open at the door from both sides; before that it stays whole and gives nothing away. First step: a picture of 5581 south and 5588 north, found and unfound.

## Independent review 2026-12-30 · 969faab22fce · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 969faab22fce
- verdict: hold
- check: tower_found_doors_smoke
- source: storage/topics/bugfixing-1224b/review-independent-186.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-30 · 951605691fa0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 951605691fa0
- verdict: land
- check: tower_found_doors_smoke
- source: storage/topics/bugfixing-1224b/review-independent-188.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
