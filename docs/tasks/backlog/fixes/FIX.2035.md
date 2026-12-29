---
id: "FIX.2035"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in a test and in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/2035-ruin-black-boxes-1227"
worktree: "mume3d-bf-2035"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2035", "branch": "fix/2035-ruin-black-boxes-1227", "started": "2026-12-27T08:36:10Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "598eb8c9945e", "verdict": "land", "check": ["test_ruin_model_reveal.py"], "remaining": "store push of the three models with their stand-in rows, bake; pictures of 2227 in and out, 9174 unfound, 113746 south", "source": "storage/topics/bugfixing-1224b/review-independent-68.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
track: "House kit track"
---

# FIX.2035 — Black boxes stand in the north wall of a ruined cottage (2227 north), seen from a normal camera
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 2227 north shows no black boxes from inside or outside; other models with the same fault are counted.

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

## Finding

Seen in a picture of FIX.1983: storage/topics/bugfixing-1224b/seen-2227/l-2227n.png. The face's wall is the model Ruined_Stone_Cottage.glb with a plank leaf, not rock; likely the model seen from inside (faces without a back), not proven.

## Cause

The black boxes are the dark back that tools/blender/door_leaves.py builds behind a cut door; in a ruin that stays up around the player it stands in the room. Three models (Ruined_Stone_Cottage, Ruined_Cabin, House_Ruined), 26 rooms, 6 seen from inside. Cure: a ruin gets no dark back and a lining no deeper than its wall; the three models are rebuilt and need a store push.

## Independent review 2026-12-27 · 598eb8c9945e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 598eb8c9945e
- verdict: land
- check: test_ruin_model_reveal.py
- remaining: store push of the three models with their stand-in rows, bake; pictures of 2227 in and out, 9174 unfound, 113746 south
- source: storage/topics/bugfixing-1224b/review-independent-68.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec, the user: "All the house kits and town tickets assign to house kit track." Handed from Bugfixing to the House kit track. Earlier work: branch fix/2035-ruin-black-boxes-1227; read the notes above before starting anew.
