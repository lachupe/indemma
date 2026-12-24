---
id: "FIX.1607"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Graphics"
review: {"reviewer": "Exit line reviewer, 2026-12-24", "model": "sonnet", "day": "2026-12-24", "sha": "3bc80cd34c1f", "verdict": "land", "check": ["lighting_smoke"], "source": "<storage>/topics/sheet-speckle-1467/review-lines.md, Final look; its two leftovers judged acceptable", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017"}
verification: {"scenario": "Walking 7360 to 7366 and back, the land outside keeps the wood's darkness without a step"}
topic_plan: "self"
fast_check: "lighting_smoke"
deep_check: "walk through the door both ways"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
stage: "baking"
branch: "fix/flat-surfaces-1467-1224"
worktree: "mume3d-flat1467"
stage_note: "package wide1224b"
assignment: {"session": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-flat1467", "branch": "fix/flat-surfaces-1467-1224", "started": "2026-12-24T17:14:16Z"}
---

# FIX.1607 — From a house beside a gloomy wood the land outside is drawn too bright and steps at the door
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From a house beside a gloomy wood the land outside is as dark as it is once outside (7360 to 7366).
- Walking out and back in, the brightness has no step.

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

## Note 2026-12-23

Found by the review of FIX.1485 (<storage>/topics/stabilize-1223/FIX.1485-review.md, finding 1), by reading, not seen drawn. MapLighting.apply_outside() lights the land outside from outdoor(), which leaves out the wood's gloom (DarkWood.under_trees). 5 of 367 doors from a roofed instance room lead to such a wood; worst 7360 to 7366 and 98628 to 9808 (gloom .55): 1.28 times too bright from above, 1.75 in first person, and one step in brightness on walking in. The step is older than FIX.1485. Outcome wanted: the land seen from the house has the gloom it has when you stand in it.

## Note 2026-12-24

Belongs to Graphics (the user's split of tickets by session, relayed by Bugfixing 2026-12-24, board 1da5c83f9626). Order: after FIX.1538 and FIX.1632.

## Note 2026-12-24

Review HOLD (same file): leaving the house flashes because keep_outside_light() leaves out the gloom; being fixed.

## Note 2026-12-24

Fixed and reviewed, fix/flat-surfaces-1467-1224 @ c86f1fdd09; picture of 7360 before and after in storage/topics/sheet-speckle-1467/pairs/wood-7360.png: the land outside is a little darker, nothing else changed. Lands with FIX.1467 after the coming bake.

## Independent review 2026-12-24 · 3bc80cd34c1f · Exit line reviewer, 2026-12-24

- reviewer: Exit line reviewer, 2026-12-24
- model: sonnet
- day: 2026-12-24
- sha: 3bc80cd34c1f
- verdict: land
- check: lighting_smoke
- remaining: The gloom of the land outside is not eased; with several ways the darkest counts.
- source: <storage>/topics/sheet-speckle-1467/review-lines.md, Final look
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Independent review 2026-12-24 · 3bc80cd34c1f · Exit line reviewer, 2026-12-24

- reviewer: Exit line reviewer, 2026-12-24
- model: sonnet
- day: 2026-12-24
- sha: 3bc80cd34c1f
- verdict: land
- check: lighting_smoke
- source: <storage>/topics/sheet-speckle-1467/review-lines.md, Final look; its two leftovers judged acceptable
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017
