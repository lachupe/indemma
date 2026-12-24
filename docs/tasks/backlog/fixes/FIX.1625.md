---
id: "FIX.1625"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "In Discovery, walking into a newly found building puts its footprint on the land at once; ground_model_smoke is green"}
topic_plan: "self"
fast_check: "ground_model_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer b6-bake", "day": "2026-12-24", "sha": "e3ac6536252b", "verdict": "land", "check": ["test_ground_model.py", "road_offsets_parity_smoke"], "remaining": "ground_model_smoke green on the baked map", "source": "storage/topics/bugfixing-1223/review-b6-bake.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.1625"]
stage: "handed-over"
branch: "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318"
worktree: "mume3d-bf-1625"
stage_note: "In the joint branch for the next bake with 17 other Bugfixing tickets. Gate on this tip (gate-joint-e.log): 16 of 16 smokes passed; red only test_door_fit (Bree's gate, House kit) and test_gate_lists (red on main too). After the bake: storage/topics/bugfixing-1223/joint-bake-branch.md."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1625", "branch": "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318", "started": "2026-12-24T18:31:10Z"}
---

# FIX.1625 — A building found while walking in Discovery gets no ground under it until the land is rebuilt (the baked watch list is always empty)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: A building found while walking in Discovery has its ground at once.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In Discovery, walking into a newly found building puts its footprint on the land at once.
- ground_model_smoke: incremental discoveries equal the fresh build.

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

## Independent review 2026-12-24 · e3ac6536252b · fresh reviewer b6-bake

- reviewer: fresh reviewer b6-bake
- day: 2026-12-24
- sha: e3ac6536252b
- verdict: land
- check: test_ground_model.py, road_offsets_parity_smoke
- remaining: ground_model_smoke green on the baked map
- source: storage/topics/bugfixing-1223/review-b6-bake.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
