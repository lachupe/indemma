---
id: "FIX.2523"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"test": "test_hand_conflicts.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_hand_conflicts tests.test_hand_layers tests.test_hand_merge tests.test_place_by_hand"
deep_check: "hand_conflict_cases_smoke, geo_tool_smoke, hand_edits_hold_smoke and the landing gate"
stage: "in-progress"
branch: "fix/placing-finds-conflicts-0101"
worktree: "mume3d-bf-1400"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1400", "branch": "fix/placing-finds-conflicts-0101", "started": "2027-01-01T21:32:50Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Antigravity worker 5724e939 (independent, read only)", "model": "antigravity", "day": "2027-01-02", "sha": "7e55ae10f6", "verdict": "land", "check": ["test_hand_conflicts.py", "hand_conflict_cases_smoke"], "source": "storage/topics/bugfixing-1230/review-2523-agy.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
---

# FIX.2523 — Whoever places or moves a room learns of a conflict at that moment; the later check only counts what slipped through
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Each tool that writes, joins or hands over places refuses a change that stands a room on another or loses a hand's place, on the whole map, and names both rooms and who placed each.
- The joined hand layer of two branches, each fine alone, is asked before the bake.
- A line written straight into the layer is a fault of the branch before any bake.
- The late checks list and count each hit with the spec and commit it came from.

## Validation

Test-only proof: `test_hand_conflicts.py`, `test_hand_merge.py`, `test_place_by_hand.py`, `test_hand_layers.py`, `hand_conflict_cases_smoke`, `geo_tool_smoke`, `clashes_smoke`, `hand_edits_hold_smoke`.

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

## Note 2027-01-01

The user, 1 Jan 2027, told that geo can show a conflict before a bake: "This is a bit late, isn't it? Whoever moves the rooms, must use the tool. Whoever places the room, must find out and know that there is a conflict. The origin should find out earlier and fix it. Not the tool." And then, on the later check: "We can add it and count times it hits and each time find out how this happened". Today: place_by_hand.py refuses a clash or lost place when it writes and puts the layer back; geo apply writes a clash and lists it only when asked; hand_merge.py, mapedit_batch.py and house_waves.py check nothing; a direct edit of data/overlays/layout_hand.json is met only by hand_edits_hold_smoke. Wanted: (1) every way of writing rooms places into a hand layer goes through one door that refuses a clash or a lost place and names both rooms and who placed the other one; (2) joining two branches edits asks the same question; (3) the late check stays as a net that records each hit with the change and the tool it came from, so that each hit is traced to its cause and that way in is closed; the count should stay 0 (the worker's wording, as is all after "Today:"; only the quoted sentences are the user's).

## Independent review 2027-01-02 · 7e55ae10f6 · Antigravity worker 5724e939 (independent, read only)

- reviewer: Antigravity worker 5724e939 (independent, read only)
- model: antigravity
- day: 2027-01-02
- sha: 7e55ae10f6
- verdict: land
- check: test_hand_conflicts.py, hand_conflict_cases_smoke
- source: storage/topics/bugfixing-1230/review-2523-agy.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
