---
id: "FIX.2004"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "walk through a house with a hidden street door from its other side, leave, look at the street: unchanged"}
topic_plan: "self"
fast_check: "tests/hidden_house_side_smoke.gd"
deep_check: "tests/hidden_way_other_room_smoke.gd"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "92a735787703", "verdict": "land", "check": ["hidden_house_side_smoke"], "remaining": "no picture; that an unfound door cannot be clicked is read, not tested", "source": "storage/topics/bugfixing-1224b/review-independent-61.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227t@e98516c1f13c040a221b9ddfeb6e5ed9612a143a"
worktree: "mume3d-bf-1782"
stage_note: "Third batch, needs a bake."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1782", "branch": "fix/bugfixing-joint-1227t@e98516c1f13c040a221b9ddfeb6e5ed9612a143a", "started": "2026-12-27T08:23:08Z"}
---

# FIX.2004 — A street rises to a hidden house door its side still covers, once the house was visited
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A street, its floor, its stair and its ground beside a house door the player has not found from that street look the same before and after the house was visited from another side, for every such side of the map (count them).
- Once the door is found from that street, the street meets it as for an ordinary door.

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

## Branch

fix/2004-street-rise-1227b @ 92a735787703ba7609be981952411b91d4e9c4a0: one commit, the same files as 52b7becb4d (gate PASSED there), without its changelog line. fix/2004-street-rise-1227 never merges.

## Independent review 2026-12-27 · 92a735787703 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 92a735787703
- verdict: land
- check: hidden_house_side_smoke
- remaining: no picture; that an unfound door cannot be clicked is read, not tested
- source: storage/topics/bugfixing-1224b/review-independent-61.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
