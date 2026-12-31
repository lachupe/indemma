---
id: "FIX.2143"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no hidden exit is without secret in the baked edges"}
topic_plan: "self"
fast_check: "a test over the baked edges, red first"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing worker (Sonnet)", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "b783004f7cb7 2026-12-30"
landed_work: "8c79174a27c5"
review: {"reviewer": "Opus reviewer a14256e208ebc4061 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "8c79174a27c5", "verdict": "land", "check": ["test_hidden_is_secret.py"], "remaining": "after the bake: pictures of the five ways, unfound and found, from both ends", "source": "storage/topics/bugfixing-1230/review-303.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "landed": "b783004f7cb7 2026-12-30"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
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

## Note 2026-12-31

31 Dec, pictures on main dd87acf460 (<storage>/topics/bugfixing-1230/caves-sheet-2.jpg): 105442 west, 113385 north and 119251 east show an open arch, 17342 south and 17860 down nothing. The capture turned Discovery on without clearing what is found, so this proves neither way. hidden_way_other_room_smoke is red for 119251 east and 17342 south (FIX.2450): when the way counts as open but not learnt, the covering room draws no cover. Next: the five ways with Discovery on and nothing found, then the smoke's case.

## Note 2026-12-31

31 Dec: the pictures of caves-2 used '#discovery on', which clears nothing; the right command is '#discovery unfound' / '#discovery found'. Both ordered for the five ways, log <storage>/topics/bugfixing-1230/hidden-ways.log. The red case of hidden_way_other_room_smoke is about a way that stands OPEN and is not learnt (work(one, true, true) empty), not about the closed unfound way.

## Note 2026-12-31

31 Dec, pictures on main dd87acf460 with '#discovery unfound' beside '#discovery found' (<storage>/topics/bugfixing-1230/hidden-ways-sheet.jpg, run scratch-bf-check-main-1230-1231-003607-3393768): unfound, all five faces show plain wall, ground or wood, no arch, no leaf. Found, 105442 west, 113385 north and 119251 east open as arches without a leaf; 17342 south (among trees) and 17860 down show hardly a difference from this view. So nothing is given away on main while the ways are shut. Still open: the state 'standing open, not yet found' (FIX.2450, W8), and what a player sees of 17342 south and 17860 down once found. Seen from the covering rooms only, not from the far ends.

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
