---
id: "FIX.2272"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "f09743ed16e4", "verdict": "land", "check": ["house_parts_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-153.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458"
worktree: "mume3d-bf-2272"
stage_note: "no bake, reviewed LAND, gate PASSED 17/17 + 12 Python"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2272", "branch": "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458", "started": "2026-12-29T11:48:20Z"}
---

# FIX.2272 — House parts' cached shapes are changed on the main thread while workers copy them
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-S1-1); no words of the user.
Outcome: the cached shapes of house parts are written by one thread at a time and no worker copies a Dictionary another thread changes.
Depends on: none
Constraints: the cause is cured, not one house; no baked output is edited by hand

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A test that reads and fills the same part from workers and the main thread is red or reports the shared write before the cure and is green after.
- Kit houses draw the same meshes as before.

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

## Cause

Found by House kit partner (HKP-S1-1), confirmed by reading: HouseKitParts.shapes() reads and writes mesh meta without a lock; bare() and facing_out() add keys to the shared Dictionaries that Stock.fetch() duplicates on worker threads. No crash seen yet.

## Independent review 2026-12-29 · f09743ed16e4 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: f09743ed16e4
- verdict: land
- check: house_parts_smoke
- source: storage/topics/bugfixing-1224b/review-independent-153.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
