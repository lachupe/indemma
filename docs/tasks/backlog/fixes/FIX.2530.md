---
id: "FIX.2530"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-towns"
verification: {"scenario": "No room inside a shell model has a generated body"}
topic_plan: "self"
fast_check: "tests/test_tower_bodies.py"
deep_check: "tests/tower_bodies_smoke.gd"
stage: "handed-over"
branch: "mapedit/towns-bake-0102@fc4b1e8799"
worktree: "mume3d-bugs-towns-0102"
stage_note: "Reviewed LAND. Needs the bake. tower_bodies and roof_walk smokes pass on this tip."
assignment: {"session": "local_bugs-towns-0102", "name": "bugs-towns", "machine": "archalpha", "worktree": "mume3d-bugs-towns-0102", "branch": "mapedit/towns-bake-0102@fc4b1e8799", "started": "2027-01-02T16:45:10Z"}
implementers: ["bugs-towns", "local_bugs-towns-0102"]
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "Claude Opus 5.6", "day": "2027-01-02", "sha": "fc4b1e879921", "verdict": "land", "check": ["test_tower_bodies.py", "tower_bodies_smoke", "roof_walk_smoke"], "remaining": "outside picture of 116238", "source": "review report of the tip to bugs-towns, 2027-01-02; its condition, both smokes on this tip, met 17:44", "topic": {}, "recorded_by": "unregistered"}
---

# FIX.2530 — Tower room 11586 in Tharbad has gaps in the corners round the round floor; dark slits north of 112397
## Goal and scope

Request: see "Found by the map edit session, 2027-01-02" below.
Outcome: a tower that has a shell model of its own gets no generated square body round it. The slits north of 112397 are rock and belong to FIX.2254, not to this ticket.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: the tower bodies, data/house_kit/tower_bodies.json, written by tools/house_lab/tower_bodies.py

## Acceptance

- From above, the Tharbad tower (11491, 116238, 11586) shows one round wall and no dark corners.
- No room of any space with a shell model, and no room inside that shell's height, has a body in data/house_kit/tower_bodies.json.
- The bodies of all other towers stay as they are.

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

## Found by the map edit session, 2027-01-02

Seen from above: storage/tmp/after-bake-0101/more2/tower-11586.png shows dark open corners between the round roof and the square wall.

## Cause 2027-01-02

Two writers for one tower: space:the-old-tower has the round shell tharbad-ruined-tower.json, and tower_bodies.py also made square bodies for 11491, 116238 and 11586 round it. The dark corners are the gap between the two. tower_bodies.py now counts every room inside a shell's height as already bodied. The slits north of 112397 are in a rock face in Emyn-nu-Fuin, not in Tharbad: see FIX.2254 (rock, not changed here).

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
- check: test_tower_bodies.py, tower_bodies_smoke, roof_walk_smoke
- remaining: outside pictures of the Bree guard tower, the Old Tower and 116238
- source: review report of the tip to bugs-towns, 2027-01-02; its condition, both smokes on this tip, met 17:44
- recorded_by: unregistered

## Independent review 2027-01-02 · fc4b1e879921 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: Claude Opus 5.6
- day: 2027-01-02
- sha: fc4b1e879921
- verdict: land
- check: test_tower_bodies.py, tower_bodies_smoke, roof_walk_smoke
- remaining: outside picture of 116238
- source: review report of the tip to bugs-towns, 2027-01-02; its condition, both smokes on this tip, met 17:44
- recorded_by: unregistered
