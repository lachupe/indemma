---
id: "FIX.2251"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Hardening"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "083f34b1f797", "verdict": "land", "check": ["room_windows_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-153.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458"
worktree: "mume3d-bf-2251"
stage_note: "no bake, reviewed LAND, gate PASSED 17/17 + 12 Python"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2251", "branch": "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458", "started": "2026-12-29T11:48:12Z"}
---

# FIX.2251 — Rooms that are not one plain cell get no windows of their own (up to 73 rooms)
## Goal and scope

Request: found 2026-12-29 while curing FIX.2203 (quay edges); no words of the user.
Outcome: an inhabited room of another size than one cell gets its windows by the same rule as a room of one cell.
Seen by reading and a count on the map: `room_windows` returns early unless the room is one plain cell. At most 73 inhabited rooms have an outside side that would otherwise take a window (upper bound: the walls were not checked). First ids: 744, 760, 1697, 2217, 2371, 2424, 2464, 2473, 2480, 2481.
Not known: how many of them a player sees without windows today, since house models bring windows of their own.

## Acceptance

- The rooms that really miss windows are counted and listed; if none does, the ticket closes with that list.
- They get windows at the right height and width, and no window stands in a door, a neighbour's wall or a hidden way.

## Validation

- A check red before the cure for one named room, and pictures of three rooms before and after.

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

## Independent review 2026-12-29 · 083f34b1f797 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 083f34b1f797
- verdict: land
- check: room_windows_smoke
- source: storage/topics/bugfixing-1224b/review-independent-153.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec: picture of 113478 north: bare wall before, two windows after. The cameras for 110147 and 115537 were blocked and show nothing; those two rest on room_windows_smoke. 58 rooms are covered by an outer model or have no wall there; whether each outer model shows windows is not checked.
