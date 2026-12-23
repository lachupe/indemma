---
id: "FIX.1520"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Laptop Stabilization"
verification: {"scenario": "A quaffed potion leaves the carried list"}
topic_plan: "self"
fast_check: "char_items_smoke"
deep_check: "landing gate"
stage: "handed-over"
branch: "fix/1520-quaff-draw-1223@c3abe68f62"
worktree: "mume3d"
stage_note: "PLEASE LAND sent; indemma-libs 6d36f057 lands first"
assignment: {"session": "144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "name": "Laptop Stabilization", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/1520-quaff-draw-1223@c3abe68f62", "started": "2026-12-23T20:09:16Z"}
implementers: ["144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "FIX.1477, 1520: lost hidden reads, quaff and draw", "Laptop Stabilization"]
review: {"reviewer": "independent Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "c3abe68f62", "verdict": "land", "check": ["indemma-libs:TestItemLines", "indemma-libs:TestCommandList", "char_items_smoke"], "source": "storage/topics/stabilize-1223/review-1477-1520.md", "topic": {}, "recorded_by": "unregistered"}
---

# FIX.1520 — MMapper does not follow quaff, so the carried list keeps a potion that was drunk
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A quaffed potion leaves the carried list once the game answers; a weapon that is drawn over is listed again (char_items_smoke, protocol_frames_smoke).
- A core without the new item command version keeps working.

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

## Also draw, 2026-12-22

Found by the same review. "draw bow" with something in hand answers "You remove a nimble blade." and then "You swiftly draw ...": the blade is carried from then on. MMapper reads that line not at all (only "You remove X from Y") and does not follow draw, so the list is not even in doubt. About 375 such lines in keep/mume-logs/elvenrunes (2007-2026), none in the 2005-2006 logs. Wanted: "You remove X." read as a remove, draw among the followed verbs. Not checked: reveal ("You found a dagger.") and mix ("You have produced ...").

## Note 2026-12-23

Cause: the library's item reader did not know quaff or draw, and read 'You remove X.' as no movement, so the core never told the client. MUME answers quaff with 'Ok.' and does not name the potion. Now quaff and draw are followed (itemCommands 8), a drunk potion leaves the carried list and a removed weapon enters it. Library indemma-libs fix/1520-quaff-draw-1223 @ 6d36f057d1 lands first, then client fix/1520-quaff-draw-1223 @ c3abe68f62. Checked: library tests 37 of 37, 7 client smokes; the client and the new library were not run together, nor on live MUME. Follow-up: shortened item verbs (qua potion) are not followed, for every verb, as before.

## Independent review 2026-12-23 · c3abe68f62ad · independent Opus reviewer

- reviewer: independent Opus reviewer
- model: opus
- day: 2026-12-23
- sha: c3abe68f62ad
- verdict: land
- check: indemma-libs:TestItemLines, indemma-libs:TestCommandList, char_items_smoke
- source: storage/topics/stabilize-1223/review-1477-1520.md
- recorded_by: 412d9d25-47c6-4343-bc8b-0c49261fa238

## Independent review 2026-12-23 · c3abe68f62 · independent Opus reviewer

- reviewer: independent Opus reviewer
- model: opus
- day: 2026-12-23
- sha: c3abe68f62
- verdict: land
- check: indemma-libs:TestItemLines, indemma-libs:TestCommandList, char_items_smoke
- source: storage/topics/stabilize-1223/review-1477-1520.md
- recorded_by: unregistered
