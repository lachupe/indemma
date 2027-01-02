---
id: "FIX.2529"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-towns"
verification: {"scenario": "Lent cave walls do not dress an elven tower, and a glass ceiling is glass outside"}
topic_plan: "self"
fast_check: "tests/test_tower_bodies.py"
deep_check: "tests/tower_bodies_smoke.gd"
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "Claude Opus 5.6", "day": "2027-01-02", "sha": "fc4b1e879921", "verdict": "land", "check": ["test_tower_bodies.py"], "source": "review report of the tip to bugs-towns, 2027-01-02", "topic": {}, "recorded_by": "unregistered"}
implementers: ["bugs-towns", "local_bugs-towns-0102"]
stage: "handed-over"
branch: "mapedit/towns-bake-0102@fc4b1e8799"
worktree: "mume3d-bugs-towns-0102"
stage_note: "Reviewed LAND. Needs the bake. tower_bodies and roof_walk smokes pass on this tip."
assignment: {"session": "local_bugs-towns-0102", "name": "bugs-towns", "machine": "archalpha", "worktree": "mume3d-bugs-towns-0102", "branch": "mapedit/towns-bake-0102@fc4b1e8799", "started": "2027-01-02T16:45:06Z"}
---

# FIX.2529 — Grey Havens: the tower house of A Large Foyer (1649, 1704) is clad in rough cave rock outside, beside 1644
## Goal and scope

Request: see "Found 2027-01-02" below.
Outcome: the tower house is a pale elven house with its glass ceiling showing outside. No new model; towers whose words name stone keep stone.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: the tower bodies, data/house_kit/tower_bodies.json, written by tools/house_lab/tower_bodies.py

## Acceptance

- Outside, 1649/1704 is pale plaster without battlements, like the houses beside it.
- From above, the glass panes of 1704 show in its roof.
- The stone towers 1648/1705, 1733/1781, Elostirion and the Mindon keep their look.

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

## Found 2027-01-02

1649 'main floor of a small tower', 1704 'A Cluttered Observatory' with a ceiling of glass panes. Outside it is a square block of rough cave rock with battlements among white elven houses, and no glass shows. Picture: storage/tmp/after-bake-0101/more2/roof-1644.png. Needs a bake or a house plan (House kit).

## Cause 2027-01-02

The walls reading of 1649 and 1704 is hewn_rock lent by the cellar 17870 under them (how.walls = building). tower_bodies.py did not know the havens kits, so it clad the tower with that reading and put battlements on it, and it closed the top over 1704 with stone although elven_roofs.json gives it glass. Now a havens tower with no walls stated in its own words is plaster without battlements, and a top room with a glass ceiling gets glass outside over a closed floor.

## Independent review 2027-01-02 · 643d1fd9ab · indemma-reviewer agent (towns)

- reviewer: indemma-reviewer agent (towns)
- model: claude-opus-5-6
- day: 2027-01-02
- sha: 643d1fd9ab
- verdict: land
- check: test_tower_bodies.py
- source: storage/topics/bugfix-0102/towns/review.md
- recorded_by: unregistered

## Independent review 2027-01-02 · fc4b1e879921 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: Claude Opus 5.6
- day: 2027-01-02
- sha: fc4b1e879921
- verdict: land
- check: test_tower_bodies.py
- source: review report of the tip to bugs-towns, 2027-01-02
- recorded_by: unregistered
