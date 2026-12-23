---
id: "FIX.1600"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "3028 east has no arch in the side plan and exits whose words name one keep theirs"}
topic_plan: "self"
fast_check: "test_side_compose"
deep_check: "old and new side plan of the whole map compared"
---

# FIX.1600 — An exit through a fence gets the jambs of an arch nobody named (3028 east)
## Goal and scope

Request: from MAPEDIT.1384, see Scope below.
Outcome: a way through a fence, a hedge or a wood is a gap in the course unless the words or the name of either room, or the door, name an arch or a doorway.
Depends on: a bake, before it shows in the game
Constraints: ADR 0493 (doorways and arches)

Fact and owner: `prop.arch` in docs/contracts/facts.json, bake/side_pieces/side_compose.py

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
