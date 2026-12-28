---
id: "FIX.1672"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "105212 has white carved stone east and the white kit south"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Pictures after a bake of 105212, 105219, 8050"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "6bd1b3f00dfa 2026-12-26"
landed_work: "ca7a9dacebb3"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1672 — Rivendell 105212: a black timber gate wall in the east and an old grey town gate in the south, where the text has white carved stone
## Goal and scope

Request: Seen after the bake nb1233, 2026-12-24 (v105212-eyes.png, v105212-play.png in storage/topics/feat-633/review-43/claude-1221/after-bake-1224/).
Outcome: Rivendell 105212 shows white carved stone where the text has it: the east wall is not the black timber gate taken from 105219 and the south is not the old grey town gate. Cure, per the notes: a hand materials row for 105219 and 105220 without that wall (culture elven) or a reading rule that takes no walls from a home into an open pavilion, then the edge step; and the white kit on the south side for 105212 and 8050.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From inside 105212 the east wall is white carved stone, not a black timber gate.
- The south side of 105212 (and 8050 north of it) wears the white rivendell_house kit, not the grey town gate.

## Validation

Needs a bake. Check feat/town-hillside-1224 and feat/rivendell-town-plan-1224 first (they change this pair). Tests: not named, not decided. Triage: storage/topics/feat-633/review-43/claude-1221/after-bake-triage-1224.md.

Capture rooms: 105212, 105219, 8050

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume
May be partly cured by feat/town-hillside-1224: read offline, the east floors now meet (white stair gone); the timber wall stays (105219's reading) and the south is unchanged.

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Origin, 2026-12-24

Seen after the bake nb1233, v105212-eyes.png and v105212-play.png in storage/topics/feat-633/review-43/claude-1221/after-bake-1224/. The east wall is look/timber/gate taken from the neighbour 105219. Needs a bake. feat/town-hillside-1224 and feat/rivendell-town-plan-1224 change this pair of rooms: check there first. Triage: storage/topics/feat-633/review-43/claude-1221/after-bake-triage-1224.md

## Checked against the hillside 2026-12-24

Read offline at 6eb11bf23f; the edge step was not run. East: the shared line lies at y -22.5 to -21.5 now and both floors at 9.2, so the white stair in the pictures goes and the two floors meet. The timber stays: the wall is owned by 105219, whose reading in data/overlays/readings_materials.json takes walls: timber from a home two rooms away (how: building), not from its own words, which name a white wooden platform with flowerboxes and a roof and no wall. The same guess stands on 105220 and 105222. Needed: a hand materials row for 105219 and 105220 without that wall (culture elven), or the reading rule not taking walls from a home into an open pavilion; then the edge step. South: the edge 8050 north, 105212 south is unchanged by the new cells (y -26.5, both floors 4.6). Its record in the last kept bake has kit elven (wallkits/elven/gate-open) on both faces, because both rooms are read as open to the sky; the north and west faces of 105212 have kit rivendell_house, the white one. Needed: the white kit on that side for both rooms.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
