---
id: "FIX.2273"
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
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "6974fc0ea4cc", "verdict": "land", "check": ["house_approaches_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-153.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458"
worktree: "mume3d-bf-2273"
stage_note: "no bake, reviewed LAND, gate PASSED 17/17 + 12 Python"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2273", "branch": "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458", "started": "2026-12-29T11:48:33Z"}
---

# FIX.2273 — A hilly room with a house door loses its hill and is drawn flat
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-S2-1); no words of the user.
Outcome: a hilly room with a house door keeps its hill, and a found ramp keeps its heights beside a house door.
Depends on: none
Constraints: the cause is cured, not one house; no baked output is edited by hand

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A made-up room with a hill and a house door keeps its hill's heights (red before the cure).
- A room with both a found ramp and a house door keeps all heights of the ramp.
- The rooms hit on the map are counted.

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

Found by House kit partner (HKP-S2-1, storage/topics/house-kit-proofread-1229/findings.md), confirmed by reading: HouseApproaches._relief_of() sets relief[2] = -1.0, the mark for no hill, whenever it lengthens a baked relief, also one that holds a hill (12 numbers). Should set it only when the relief was empty. Second case there: the zero-filled lifts are copied over the found relief. How many rooms are hit is not counted; not seen in the game yet. HKP-S2-2 and S2-3 (low) stay in the findings file.

## Independent review 2026-12-29 · 6974fc0ea4cc · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 6974fc0ea4cc
- verdict: land
- check: house_approaches_smoke
- source: storage/topics/bugfixing-1224b/review-independent-153.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
