---
id: "FIX.2143"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "no hidden exit is without secret in the baked edges"}
topic_plan: "self"
fast_check: "a test over the baked edges, red first"
deep_check: "landing gate"
track: "Bugfixing"
stage: "in-progress"
branch: "fix/hidden-and-clefts-bake-1230"
worktree: "mume3d-bf-2143"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2143", "branch": "fix/hidden-and-clefts-bake-1230", "started": "2026-12-30T11:16:36Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing worker (Sonnet)", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a14256e208ebc4061 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "8c79174a27c5", "verdict": "land", "check": ["test_hidden_is_secret.py"], "remaining": "after the bake: pictures of the five ways, unfound and found, from both ends", "source": "storage/topics/bugfixing-1230/review-303.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
---

# FIX.2143 — Five hidden ways are not marked secret, so Discovery mode shows them openly
## Goal and scope

Request: found by the Bugfixing session on 28 Dec while listing the door seats of FIX.2036.
Outcome: a way the map flags hidden is concealed like every other secret way, whichever of its two faces carries the door flag. Decide per way whether the hidden flag stands for a secret (the default) or is a map error.
Depends on: none
Constraints: ADR 0504 (hidden ways are never given away); exits decide passage, readings the view.

Fact and owner: face.secret, written by the edges step from room_facts/presentation.py secret_door(); the client reads it through KnownWays.secret_of().

## Acceptance

- No exit with the HIDDEN flag is without `secret` in the baked edges, over the whole map; a test counts it.
- The six known: 105442 west, 113385 north, 119251 east, 17342 south, 4599 east and 17860 down show no door, name or opening in Discovery mode until found, and show the way once found.
- A way whose hidden flag is judged a map error is listed with the room's words.

## Validation

A test over the baked edges, red first; Discovery pictures unfound and found of two of the rooms.

## Decisions and evidence

Cause as read, not proven by a run: the hidden face has DOOR and HIDDEN, the way back has no DOOR; exit_rule.without_door() takes the one-sided DOOR off and leaves HIDDEN; secret_door() asks for both, so `secret` is false, while discovery.hidden stays true. Everything that conceals reads `secret`. `door_kept` (FIX.927) already keeps a one-sided door by a seed line. Notes: storage/topics/bugfixing-1224b/2036-findings.md.

## Handoff / resume

Updated: 2026-12-28 (CET)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: pick up
Blockers / unverified: none

## Decisions and evidence

28 Dec: this ticket would reverse half of a ruling of the user (ADR 0396, 2026-12-16: 'a one-face door is no door and no secret'), so nothing is built. Table of the six with the rooms' words: storage/topics/bugfixing-1224b/2143-findings.md. By their words 113385 n, 119251 e, 105442 w and 17342 s are truly hidden, 17860 d likely, 4599 e doubtful (perhaps a map error). Proposal if the user agrees: concealed again until found, still without a door leaf; crossing from either end finds it.

## Question for the user

- On 16 Dec you ruled that a one-face door is no door and no secret. Six such ways are flagged hidden and Discovery mode shows them openly. May they be hidden until found again, still without a door?

## Decision 2026-12-30 (the user)

Asked: 'May I hide those five ways until they are found, and leave 4599 east open?' (option 1 of 2). The user: '1 hide'. So 113385 north, 119251 east, 105442 west, 17342 south and 17860 down are hidden until found, still without a door; going through from either end finds them. 4599 east stays open: its hidden flag is treated as a probable map error and comes off the seed row with the room's words as evidence. ADR 0396 is amended. Changes what the bake writes: next bake, no bake of its own. Acceptance reads so: no exit with the hidden flag is without secret in the baked edges, 4599 east having lost its flag.

## Independent review 2026-12-30 · 8c79174a27c5 · Opus reviewer a14256e208ebc4061 (independent, read only)

- reviewer: Opus reviewer a14256e208ebc4061 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 8c79174a27c5
- verdict: land
- check: test_hidden_is_secret.py
- remaining: after the bake: pictures of the five ways, unfound and found, from both ends
- source: storage/topics/bugfixing-1230/review-303.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
