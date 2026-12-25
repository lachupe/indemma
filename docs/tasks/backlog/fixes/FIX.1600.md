---
id: "FIX.1600"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "3028 east has no arch in the side plan and exits whose words name one keep theirs"}
topic_plan: "self"
fast_check: "test_side_compose"
deep_check: "old and new side plan of the whole map compared"
requests: ["MAPEDIT.1384"]
implementers: ["5c706dba-8892-4335-afe1-17812ce98dea", "FIX.1579 1600 ladder and fence arch"]
landed: "e218f31a205a 2026-12-24"
landed_work: "e218f31a205a"
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "opus", "day": "2026-12-23", "sha": "e218f31a205a", "verdict": "land", "check": ["test_side_compose.py"], "remaining": "a bake, then a look in the game at the five ways", "source": "reviewer agent's report in session fix-1579-1600-43ced8, 2026-12-23", "topic": {}, "recorded_by": "5c706dba-8892-4335-afe1-17812ce98dea", "landed": "e218f31a205a 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1600 — An exit through a fence gets the jambs of an arch nobody named (3028 east)
## Goal and scope

Request: from MAPEDIT.1384, see Scope below.
Outcome: a way through a fence, a hedge or a wood is a gap in the course unless the words or the name of either room, or the door, name an arch or a doorway.
Depends on: a bake, before it shows in the game
Constraints: ADR 0493 (doorways and arches)

Fact and owner: `prop.arch`, owned by `bake/props/decide.py:one`; the rule is written in its row

## Acceptance

- 3028 east and its far side 3029 west have no arch frame and no arch piece.
- A fence, hedge or wood exit whose words, room name or door name an arch or a doorway keeps its arch.
- No other exit of the map changes; the changed ones are listed here.

## Validation

Fast: `test_side_compose`. Deep: an old and a new side plan of the whole map compared record by record.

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

## Scope

From MAPEDIT.1384. 3028 east is an arch_open of 2.8 x 2.42 in a fence course: two loose jambs; neither room's words name an arch. Wanted: no arch frame in a fence unless words or a door name one. Start at side_frame.frame_of: why is etype archway there.

## Cause, change and count 2026-12-23

Cause: the props reading of 3028 guesses 'exit east (doorway)' from the name of the room across only; bake/props/decide.py makes it an archway prop, bake/edges/doors.py an arch way, side_compose types it archway, side_frame.frame_of() frames it arch_open in the fence the terrain laid. Change: side_compose.unnamed_arch(): in a fence, hedge or wood course an archway is a gap unless the side's words, either room's words or name, or the door name an arch or a doorway; a way a wall kit carries is never judged. side_frame.arch_stands() refuses the client's arch with it. Old and new side plan of the whole map (36276 sides), on the test machine's baked edges: 5 ways change from archway to gap, nothing else: 3028 east/3029 west, 21658 west/21659 east (Entrance to the Orchard, between the aspens), 112241 south/112244 north (opening in the palisade), 117061 south/118004 north (broad break in the hedge), 106056 east/111059 west (Mirkwood hills). Fence, hedge or wood arches that stay because words name an arch or doorway: 3425 south, 5733 north, 7332 north, 8013 east, 11012 north, 3944 west, 7228 south, 11329 north, 111350 east, 115170 east. Needs a bake to show in the game; nothing seen in the game yet. The first version (fe38f51da8) also took 19 kit doorways (Moria, tents, hobbit rooms); 6f11afdce2 mends it.

## Independent review 2026-12-23 · ca47baaf6dad · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-23
- sha: ca47baaf6dad
- verdict: land
- check: test_side_compose.py
- remaining: a bake, then a look in the game at the five ways
- source: reviewer agent's report in session fix-1579-1600-43ced8, 2026-12-23
- recorded_by: 5c706dba-8892-4335-afe1-17812ce98dea

## Independent review 2026-12-23 · e218f31a205a · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-23
- sha: e218f31a205a
- verdict: land
- check: test_side_compose.py
- remaining: a bake, then a look in the game at the five ways
- source: reviewer agent's report in session fix-1579-1600-43ced8, 2026-12-23
- recorded_by: 5c706dba-8892-4335-afe1-17812ce98dea

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
