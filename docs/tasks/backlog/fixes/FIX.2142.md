---
id: "FIX.2142"
kind: "fix"
status: "superseded"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "117032 west shows a gate as high as its wall"}
topic_plan: "self"
fast_check: "a test on the height rule, red first"
deep_check: "landing gate"
closed: "2026-12-28"
superseded_by: "FIX.1945"
---

# FIX.2142 — A tall timber gate stands in a wall that reaches only to the waist
## Goal and scope

Request: found by the Bugfixing session on 28 Dec while judging pictures for FIX.2036 (117032 west, seen from the field).
Outcome: a gate standing in a low wall or fence of the open land is about as high as that wall, by a rule, not a room list. Not part of it: buildings' own doors (FIX.2036) and town gates.
Depends on: none
Constraints: ADR 0427 (never a single archway); the bake decides a door's look, the game only its state; the look words in the readings are kept.

Fact and owner: the height of a way object's gate leaf; find the owner with `tools/facts.py who`.

## Acceptance

- 117032 west (the row 118228:east|118615:west) shows a gate about as high as the drystone wall beside it.
- The rule covers the other fourteen: 104517 w, 119764 e, 104714 w, 108301 w, 110312 e, 113066 w, 113719 w, 114131 w, 1485 n, 18826 s, 2125 n, 5490 n, 7325 s, 99028 w; each is looked at, and any whose words name a tall gate keeps it with the words quoted.
- The gap in the wall is closed by the gate and its posts; no opening is left beside it.
- No gate in a high wall, a town wall or a palisade changes.

## Validation

A test on the rule, red first; a count over the whole map before and after; pictures of five of the rooms.

## Decisions and evidence

Building doors 3 or more high, drawn by the way object, one face on open land in a low course, the other face a separately drawn space: 15 rows. Notes: storage/topics/bugfixing-1224b/2036-findings.md, picture storage/topics/bugfixing-1224b/2036-seat-before-after.png.

## Handoff / resume

Updated: 2026-12-28 (CET)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: pick up
Blockers / unverified: none

## Superseded 2026-12-28 by FIX.1945

the same gates; FIX.1945 is older and names the cause
