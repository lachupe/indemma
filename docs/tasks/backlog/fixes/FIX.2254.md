---
id: "FIX.2254"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A water room's answer is the same whatever room is asked first; 112397 and 112394, one open swamp, are both open"}
topic_plan: "self"
fast_check: "test_room_facts"
deep_check: "room_sky_smoke"
landed: "d9cd85f0bf33 2026-12-31"
landed_work: "0c034a0eb269"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "opus", "day": "2026-12-30", "sha": "0c034a0eb269", "verdict": "land", "check": ["test_room_facts.py", "room_sky_smoke"], "source": "storage/topics/hardening-1230/review-FIX.2254.md; the look at 112397 was done 2026-12-31, see the note", "landed": "d9cd85f0bf33 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
closed: "2026-12-31"
---

# FIX.2254 — Whether a water room lies under rock depends on which room is asked first, where ways lead one way
## Goal and scope

Request: found while measuring PERF.303 (independent review, 29 Dec 2026).
Outcome: whether a water room lies under rock no longer depends on which room is asked first.
Depends on: none
Constraints: bake input; one rule in both languages (bake/room_rules/room_facts/sky.py, tools/found_gd/rooms/sky_rule.gd).

## Acceptance

- A body of water is one, whichever way its exits lead: every room of it has the same answer, whatever room is asked first, in both languages.
- 112397 and 112394, one open swamp in Emyn-nu-Fuin, are both open; no other room of the shipped map changes.

## Validation

test_room_facts.py, room_sky_smoke, test_sky_parity.py; after the bake a look at 112397.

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

## Note 2026-12-29

Found while measuring PERF.303 (independent review, 29 Dec). SkyRule.sunless_water() (tools/found_gd/rooms/sky_rule.gd) and Sky._fill_water() (bake/room_rules/room_facts/sky.py) walk the water from one room along its ways and write the answer for every room met. Where a way leads one way only, the walk begun in A meets B but not the other way round, so B's answer is whichever walk came last. Known case: 112394 leads nowhere; 112397 (beside a tunnel) and 112410 lead into it. The bake fills in a fixed order, so it always gives the same answer, but by order and not by rule; the Godot pass gave two answers in one run. Not traced by a run; not counted how many rooms are concerned. Acceptance: a water room's answer does not depend on the order of asking, in both languages; the rooms whose answer changes are listed and looked at. Bake input.

## Independent review 2026-12-29 · 70a22df1e501 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 70a22df1e501
- verdict: land
- check: test_room_facts.py
- remaining: the tests' largest body has 3 rooms, so the old 80-room limit is unguarded; one empty commit with the mirror line on top; gate; bake; a look at 112397
- source: storage/tmp/hardening/review-2254.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Note 2026-12-29

State 2026-12-29 16:15: tip 5ce9636cab07b1e40352424cc6ed7f1aadc515aa (the reviewed 70a22df1e5 and one empty commit with the mirror line). Review LAND. Landing gate PASSED in 322 s: 5 of 5 Godot parts, 40 Python modules; needs a bake. waterfront_smoke with the map: 221 checks ok. handover_check REFUSED: 111 commits behind main, and the store. Not handed over on purpose: it is for the bake after 29 December, so merge main once that landing is in, pull the store, import, gate again, then hand over. After the bake: a look at 112397.

## Independent review 2026-12-30 · 0c034a0eb269 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-30
- sha: 0c034a0eb269
- verdict: land
- check: test_room_facts.py, room_sky_smoke
- remaining: a look at room 112397 after the bake
- source: <storage>/topics/hardening-1230/review-FIX.2254.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Look after the bake, 2026-12-31

Pictures of 112397 on main with bake 45f5fd1905 (eyes and raised): open swamp water under open sky, natural shore, joined with the open water south of it. The remaining look is done. Pictures: storage/topics/town-reports-1231/pics-main/water-room.png, water-raised.png. Seen beside it, not this ticket: thin dark flat slits in the rock face north of the water.

## Independent review 2026-12-30 · 0c034a0eb269 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-30
- sha: 0c034a0eb269
- verdict: land
- check: test_room_facts.py, room_sky_smoke
- remaining: none
- source: storage/topics/hardening-1230/review-FIX.2254.md; the look at 112397 was done 2026-12-31, see the note
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2026-12-30 · 0c034a0eb269 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-30
- sha: 0c034a0eb269
- verdict: land
- check: test_room_facts.py, room_sky_smoke
- source: storage/topics/hardening-1230/review-FIX.2254.md; the look at 112397 was done 2026-12-31, see the note
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
