---
id: "FIX.2029"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in a test and at the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "64d16446fea8", "verdict": "land", "check": ["cave_floor_holes_smoke"], "remaining": "none", "source": "storage/topics/bugfixing-1224b/review-independent-63.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1227g@6ac6669312533396237e861c8a8f124106b015b7"
worktree: "mume3d-bf-2029"
stage_note: "Reviewed (63: land) at 64d16446fea89d56e710a0ca2b220d05d3521a41; merged for landing, gate running."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2029", "branch": "fix/bugfixing-nobake-1227g@6ac6669312533396237e861c8a8f124106b015b7", "started": "2026-12-27T08:41:28Z"}
---

# FIX.2029 — Two questions about hidden ways answer 'known' when the map or the room is missing (DiscoveryPolicy.way_unknown, RoomExits.hidden_hatch)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- When the map or the room is missing, a way counts as hidden; ordinary doors do not vanish.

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

Review 59 of FIX.2022: discovery_policy.gd:323 answers known for a null map or a room not in the table; room_exits.gd:452 answers not hidden for a null catalogue. No leak found in the callers read, not all were read. ADR 0504: when it is not known the answer is hidden. Read all callers, turn the default, one test. Take the untested cases of cave_floor_holes_smoke along: an ordinary way still cut, a storey change, a rebuild after the find, a room missing from the catalogue, a changed views_serial.

## Judged 2026-12-27

Accepted by Bugfixing, in independent review (63).

## Independent review 2026-12-27 · 64d16446fea8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 64d16446fea8
- verdict: land
- check: cave_floor_holes_smoke
- remaining: none
- source: storage/topics/bugfixing-1224b/review-independent-63.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
