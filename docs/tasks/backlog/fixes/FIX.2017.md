---
id: "FIX.2017"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in a test and in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "15417fca5f83 2026-12-28"
landed_work: "d67747a9cbe6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "15417fca5f83", "verdict": "land", "check": ["test_layout_py_placement.py"], "remaining": "after the bake: hand_edits_hold_smoke; pictures of 98918 n, 98914, 117421", "source": "storage/topics/bugfixing-1224b/review-independent-77.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "15417fca5f83 2026-12-28"}
stage: "live"
stage_note: "Missing to close: the rest of the work: after the bake: hand_edits_hold_smoke; pictures of 98918 n, 98914, 117421; a review of what landed (7 commit(s) with changes after the judged 15417fca5f83) \u00b7 planned: scenario \u00b7 the acceptance lines hold in a test and in pictures of the named rooms"
---

# FIX.2017 — A house front's door is half buried in the slope before it (98918 north)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The ground before a house front never covers its door's foot: 98918 north, and every front counted over the map.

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

## Evidence

Picture of main c7a5ea6b09: storage/topics/bugfixing-1224b/seen-main-c7a5/t1814-98918-0.png (brightened in zoom.png): the ground climbs across the round door from the right foot to over a third of its height on the left. The front is known to the layout since FIX.1814; the ground before it is not level. Count the fronts whose ground covers the door's foot.

## Cause

Not the ground: the ruined house of the same place covers 98918 past its middle, and a hut with the side door stands inside the house. 7 of 170 side doors stand like that (98918 n, 116167 s, 104517 w, 104714 w, 9578 n, 10343 e, 118849 n). Rule: such a door goes on the house's own wall. Findings: storage/topics/bugfixing-1224b/2017-findings.md.

## Trial of 27 Dec

Doors hung at the footprint's face were rejected on pictures (seen-2017-sheet.png): larger than the houses and free-standing. Kept: the house stands clear of the room before it (98918). The seven doors go to FIX.2036's seat rule.

## Independent review 2026-12-27 · 15417fca5f83 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 15417fca5f83
- verdict: land
- check: test_layout_py_placement.py
- remaining: after the bake: hand_edits_hold_smoke; pictures of 98918 n, 98914, 117421
- source: storage/topics/bugfixing-1224b/review-independent-77.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: holds. 98918 north shows the door down to its foot; 98914 and 117421 stand level (storage/rented/results/probe-look-nb4-1228-1228-075758-3343818/pics/2017_*.png).
