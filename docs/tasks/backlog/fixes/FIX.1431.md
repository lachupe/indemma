---
id: "FIX.1431"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The player arriving in 17109, 4770 and 98277 stands clear of every well"}
topic_plan: "self"
fast_check: "a smoke of the arrival spot"
deep_check: "tools/quick_gate.sh --landing"
landed: "16782ffce895 2026-12-24"
landed_work: "16782ffce895"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet worker of the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["arrival_off_wells_smoke"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "16782ffce895 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1431 — The player's own arrival spot lies in a stairwell in 17109, 4770 and 98277
## Goal and scope

Request: none of the user's; split from FIX.1323 on 2026-12-22 (topics/stabilize-1221/plans2/FIX.1323.md and ADVICE2.md, Batch, own tickets).
Outcome: the player arriving in 17109, 4770 or 98277 stands clear of the wells of the ways up and down.
The spot is walker.gd's (spot_in_room(), player_spot()), held by House kit.
Depends on: none
Constraints: where a well is, RoomExits.in_stairwell() says; it is asked, not copied.

Fact and owner: the player's arrival spot, src/runtime/app/walker.gd; its row in facts.json is still to be looked up

## Acceptance

- Arriving in 17109, 4770 and 98277 by each of their ways, the player's feet are 0.2 or more off every well.
- An arrival spot that is clear today does not move.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Evidence 2026-12-22

A Python copy of the arrival spot and of KeptClear.wells() on the shipped data/world puts the player's feet (0.2) in a well in
these three rooms, of 4163 with a way up or down. No Godot run has confirmed it: confirm it first. The copy leaves out
props, StandClear and arrivals by up or down.

## Note 2026-12-23

Scope after review (2026-12-23): the first acceptance line holds for the level ways of 17109, 4770 and 98277. An arrival by a way up or down stays at the stair's mouth as on main. By a Python count 136 level points in 123 rooms lay in a well; 135 find a clear place 0.5 to 3.0 m off.

## Independent review 2026-12-23 · b8edce62b74f · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: b8edce62b74f
- verdict: land
- check: arrival_off_wells_smoke
- source: <storage>/topics/bugfixing-1223/review-edit2.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: arrival_off_wells_smoke
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
