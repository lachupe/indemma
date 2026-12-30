---
id: "FIX.1689"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1689 — Cave rock with a named stone shows no tool marks: 481 of 1,312 hand-cut cave rooms look like plain natural rock
## Goal and scope

Found by the orc caves study (FEAT.776); the user, 2026-12-25: "This might be a general issue everywhere".
A cave room that hands cut (owner rough or finished) should show tool marks. `surface_of()` in bake/cave_shell/tone.py returns the named rock (granite, slate, limestone ...) before it asks who cut the wall, so a hacked granite tunnel is drawn as plain granite.
Measured on the world of 25 December: 1,312 hand-cut cave rooms; 753 show marks, 481 lose them to a named stone, 78 are earth, mud or ice. Most lost: the Troll Warrens 147, Goblin-town 131, the Troll Caves 57, Dol Guldur 36, Dunland 26 (these five include a few earth and mud rooms).
Outcome: the stone keeps its colour and grain and also shows the marks of the hands that cut it.

## Acceptance

- Every hand-cut cave room with a named stone shows both the stone and tool marks; natural rooms of the same stone show none.
- Earth, mud and ice rooms are unchanged.

## Validation

A rule test on made-up rooms (stone named or not, hand-cut or natural). Pictures of one granite tunnel and one slate room before and after.

## Decisions and evidence

See the study: indemma-knowledge `readings/orc-caves-2026-12-25/` (README.md, plan.md). Proposals there are not decided.

## Handoff / resume

Updated: 2026-12-25 CET
Commit: none in mume3d; study on indemma-knowledge main 1b3afcd
Implemented: nothing
Validation: none
Next action: design with the shell owner: marks as a layer over the stone, not a 17th surface (the 16 are full); same bake as the Great Hall dome

## Seen in pictures, 2026-12-25

Goblin-town 9317, 9362, 9225, 9236, 108555 on main 525c8f09f3: granite is drawn as large orange speckles stretched over floor, walls and roof, where the words say dark rock (9397 "carved out of the dark rock of this mountain"). The stone's own colour, grain size and stretching belong in this repair, together with the tool marks. Pictures: storage topics/orc-caves/today.

## House kit check 2026-12-30

Fix b540e0e237 is on main and in tonight's world. No new picture was taken.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
