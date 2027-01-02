---
id: "FIX.2540"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "bugs-towns"
verification: {"scenario": "Both flanks and the plaque turn their worked side to the passage"}
topic_plan: "self"
fast_check: "tests/test_fornost_round2.py"
deep_check: "The rule reads the worked side from the model; nothing else uses it"
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "Claude Opus 5.6", "day": "2027-01-02", "sha": "fc4b1e879921", "verdict": "land", "check": ["test_fornost_round2.py"], "source": "review report of the tip to bugs-towns, 2027-01-02", "topic": {}, "recorded_by": "unregistered"}
implementers: ["bugs-towns", "local_bugs-towns-0102"]
stage: "handed-over"
branch: "mapedit/towns-bake-0102@fc4b1e8799"
worktree: "mume3d-bugs-towns-0102"
stage_note: "Reviewed LAND. Needs the bake. tower_bodies and roof_walk smokes pass on this tip."
assignment: {"session": "local_bugs-towns-0102", "name": "bugs-towns", "machine": "archalpha", "worktree": "mume3d-bugs-towns-0102", "branch": "mapedit/towns-bake-0102@fc4b1e8799", "started": "2027-01-02T16:45:13Z"}
---

# FIX.2540 — Fornost 3855 Under the Wall: both side walls and the bronze plaque turn their back to the passage
## Goal and scope

Request: FIX.2533, fault list of 2027-01-02: "3855: side walls plain brown, no stone".
Outcome: the stone courses of both passage walls and the plaque face the passage.
Fact and owner: the hand rows of mume:2205711 in data/overlays/readings.json (MAPEDIT.1643)

## Acceptance

- From inside 3855, both side walls show dressed stone courses and pilasters, not a flat brown face.
- The bronze plaque on the west side can be seen from the passage.
- The six metres in the middle stay free.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

Cause: the exported model has its worked side at -x; the rows turned it away from the passage (west facing 180, east facing 0), and the old test asserted that wrong turn. Undo: facing back to 180, 0 and 180. Bake input: readings.json (props step). No hand layout changes.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2027-01-02 · 643d1fd9ab · indemma-reviewer agent (towns)

- reviewer: indemma-reviewer agent (towns)
- model: claude-opus-5-6
- day: 2027-01-02
- sha: 643d1fd9ab
- verdict: land
- check: test_fornost_round2.py
- source: storage/topics/bugfix-0102/towns/review.md
- recorded_by: unregistered

## Independent review 2027-01-02 · fc4b1e879921 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: Claude Opus 5.6
- day: 2027-01-02
- sha: fc4b1e879921
- verdict: land
- check: test_fornost_round2.py
- source: review report of the tip to bugs-towns, 2027-01-02
- recorded_by: unregistered
