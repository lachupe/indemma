---
id: "FIX.1097"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "main"
stage_note: "Laptop stabilization session, 2026-12-19"
assignment: {"session": "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T07:40:25Z"}
---

# FIX.1097 — Ost-in-Edhil: five ways reach into the next room (13253, 13254, 13255, 13294 slopes; 99129 stairs)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: a new test: test_way_stays_in_its_rooms.py (to be written by the fix: a slope or stair way draws only between its own two rooms and never reaches into the next room).

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Found 2026-12-12 (pkg29 gate)

bake/tools/vertical_ways_census.py over pkg29's baked world: piece_into_neighbour 5 (ceiling 3; main has 0 of these). All in frame space:ost-in-edhil, from the temple batch:
13253 up slope into 13250; 13254 up slope into 13251; 13255 up slope into 13252; 13294 up slope into 13295; 99129 up stairs into 13291.
The user (2026-12-12): raise the ceiling 3 -> 5 to land pkg29 for the release; lower it back to 3 or below when these are fixed.

## Capture

Capture rooms: 13253, 13254, 13255, 13294, 99129
Look from the south at the ways between the rooms.
