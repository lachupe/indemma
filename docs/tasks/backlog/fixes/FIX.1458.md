---
id: "FIX.1458"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "every caller names the family by the room and its sky"}
topic_plan: "self"
fast_check: "test_room_facts, test_layout_facts, masonry_rule_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh Opus reviewer, 24 Dec", "day": "2026-12-24", "sha": "aa0714c1a9ac", "verdict": "land", "check": ["masonry_rule_smoke"], "source": "storage/topics/bugfixing-1223/review-1458.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Sonnet fixer, Bug fix tickets"]
stage: "handed-over"
branch: "fix/1458-family-asks-the-sky-1224@aa0714c1a9ac04cae042a043aea4c30a1061eec9"
worktree: "mume3d-bf-1458"
stage_note: "Review LAND, landing gate passed, needs a bake. Merges cleanly with fix/bugfixing-bake-b-1224."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1458", "branch": "fix/1458-family-asks-the-sky-1224@aa0714c1a9ac04cae042a043aea4c30a1061eec9", "started": "2026-12-24T18:50:52Z"}
track: "Bugfixing"
---

# FIX.1458 — Four callers still ask the default masonry family without the room's sky (finish_of_room, wall_depths, frames.py, legend_house)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: every caller that asks for a room's default masonry family gives the room's sky, so a cave is never taken for a building.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- finish_of_room(), wall_depths(), frames.py and legend_house ask default_family() with the room's sky, or the record says why one needs none.
- Rooms whose family changes are counted and named.

## Validation

- `test_room_facts`, `test_layout_facts`, `masonry_rule_smoke`: a room under a rock ceiling and one under the sky get the family of their sky from every caller.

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

## Found 2026-12-22 (Big Stabilization)

Leftovers of MAPEDIT.1469, found in batch 3. default_family() needs the sky to tell a building from a cave.

## Note 2026-12-24

103125 Dugout Room has a packed earth floor by its words, and the roof rule gives it a built finish. Accepted: the finish is used only round up and down ways and the room has level exits only, so nothing drawn changes.

## Independent review 2026-12-24 · aa0714c1a9ac · fresh Opus reviewer, 24 Dec

- reviewer: fresh Opus reviewer, 24 Dec
- day: 2026-12-24
- sha: aa0714c1a9ac
- verdict: land
- check: masonry_rule_smoke
- source: storage/topics/bugfixing-1223/review-1458.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
