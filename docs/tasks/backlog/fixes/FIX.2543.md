---
id: "FIX.2543"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-towns"
verification: {"test": "tests/props_seeding_smoke.gd: no open-air piece of the region lies in a built room, and crates and pots stay"}
topic_plan: "self"
fast_check: "tests/props_seeding_smoke.gd"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "Claude Opus 5.6", "day": "2027-01-02", "sha": "8c349a4e1591", "verdict": "land", "check": ["props_seeding_smoke"], "source": "review report to bugs-towns, 2027-01-02", "topic": {}, "recorded_by": "unregistered"}
implementers: ["bugs-towns", "local_bugs-towns-0102"]
stage: "handed-over"
branch: "fix/2543-built-floors-0102@8c349a4e15"
worktree: "mume3d-bugs-towns-0102"
stage_note: "Reviewed LAND. No bake. props_seeding smoke passes at 767a3e788e with identical files; full gate runs with the no-bake pack."
assignment: {"session": "local_bugs-towns-0102", "name": "bugs-towns", "machine": "archalpha", "worktree": "mume3d-bugs-towns-0102", "branch": "fix/2543-built-floors-0102@8c349a4e15", "started": "2027-01-02T16:10:34Z"}
---

# FIX.2543 — Logs, stumps and stones of the region lie on the floors of built rooms (3914 and about 2900 more)
## Goal and scope

Request: FIX.2533, fault list of 2027-01-02: "3914/3915: signpost, log and notice board inside the bath house" (the log).
Outcome: the things a region leaves lying about lie outdoors and in caves, never on the floor of a built room.
Fact and owner: the seeded accents: src/runtime/rooms/room_seeding.gd

## Acceptance

- No log, stump, plant or stone seeded from the region lies in an indoor room that is no cave.
- Caves and outdoor rooms keep theirs, drawn as before.
- Things the words or the hand layer put in a room stay.

## Validation

- tests/props_seeding_smoke.gd: no open-air piece of the region in a built room, built rooms keep crates and pots. It fails on the code before the fix.
- A picture of 3914 from above shows no log.

## Decisions and evidence

Cause: the region eriador (data/overlays/regions.json) lists stones and log_small as accents; the bake copies the list onto every room of the region and RoomSeeding.seeded_items() scatters it without asking whether the room is a building. Counted in the baked rooms: about 2900 built indoor rooms carry such a list. Runtime only, no bake.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2027-01-02 · 8c349a4e1591 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: Claude Opus 5.6
- day: 2027-01-02
- sha: 8c349a4e1591
- verdict: land
- check: props_seeding_smoke
- source: review report to bugs-towns, 2027-01-02
- recorded_by: unregistered
