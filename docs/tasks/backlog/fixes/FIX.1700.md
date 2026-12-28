---
id: "FIX.1700"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "105228 west and 105229: the curving bridge has no wall foot in the air"}
topic_plan: "self"
fast_check: "the side piece tests"
deep_check: "landing gate and the picture or count named in the verification"
landed: "2798a852e4a3 2026-12-28"
landed_work: "d67747a9cbe6"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["test_open_span_sides.py"], "source": "storage/topics/bugfixing-1224b/review-independent-102.md", "landed": "2798a852e4a3 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1700 — 105228 A High, White Bridge: a full stone wall stands with its foot in the air beside the bridge
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 105228 west and 105229: the curving bridge has no wall foot in the air.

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

## Seen 2026-12-25

Picture t-105228-west.png (run fix-roof-spire-1496-1225-1225-032711-3263114, 105228 looking west): a full stone wall hangs with its foot in the air beside the high bridge. The words of 105228: "a high, white bridge . this high bridge is very narrow and seems fragile although neither your feet nor the winds seem to be able to shake it in the slightest way. the banisters have been carefully carved over years - or even decades - to show times and events of old. on the banisters stand narrow flowerboxes of clay in which countless well-smelling herbs of healing or appeal grow." Banisters carved, with flowerboxes on them: no stone wall. The room is a half-size bridge 4.6 m up (bridge:marble@east, MAPEDIT.33 step 2, MAPEDIT.72). Cause not proved; it does not come from FIX.1496 (that touches lid eaves and ceiling skirts only); whether main shows it the same was not compared. Check first which piece draws the wall (a wall kit side of 105228 or of the room below, 105220/105221) before changing anything.

## Independent review 2026-12-25 · f15a5878d6a9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: f15a5878d6a9
- verdict: land
- check: test_open_span_sides.py
- remaining: 105229, the other half of the bridge; after the bake: 105228 north, south and west bare with open_by bridge, pictures from the west and from below; the west end without a rail
- source: storage/topics/bugfixing-1224b/review-independent-1700.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 3c7cd19f0b66 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 3c7cd19f0b66
- verdict: land
- check: test_open_span_sides.py
- remaining: after the bake: 105228 and 105229 bare with open_by bridge; plot houses at 105224, 105221 and Elsurion's balcony compared; pictures of 105228 west and from below, 105229 from inside and from 105224; the west end of 105228 has no rail
- source: storage/topics/bugfixing-1224b/review-independent-1700.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Capture

Capture rooms: 105228, 105229

## Independent review 2026-12-27 · 3c7cd19f0b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 3c7cd19f0b
- verdict: land
- check: test_open_span_sides.py
- remaining: pictures of 105228 west and from below, and 105229
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Pictures on main 27 Dec

NOT CURED: from 105228 looking west a full wall still hangs over the bridge with its foot in the air. Find whose wall it is now. (main 049c22b380, storage/topics/bugfixing-1224b/seen-close-doubt.png; seen by the session Bugfixing.)

## Independent review 2026-12-27 · 3c7cd19f0b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 3c7cd19f0b
- verdict: land
- check: test_open_span_sides.py
- remaining: the wall west of 105228 still hangs over the bridge on main 049c22b380: find its owner
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 2798a852e4a3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 2798a852e4a3
- verdict: land
- check: test_open_span_sides.py
- remaining: after the third batch's bake: pictures of 105228, 105229 and 117068
- source: storage/topics/bugfixing-1224b/review-independent-74.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: holds. 105228, 105229 and 117068: no wall foot in the air beside the bridges (storage/rented/results/probe-look-nb4-1228-1228-075758-3343818/pics/1700_*.png).

## Independent review 2026-12-28 · 6bd69ee95379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_open_span_sides.py
- source: storage/topics/bugfixing-1224b/review-independent-102.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
