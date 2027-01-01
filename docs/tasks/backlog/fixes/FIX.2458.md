---
id: "FIX.2458"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House Kit Grey Havens"
verification: {"visual": "Forlond 1757 board clear of parapet, five benches, both paths open"}
topic_plan: "self"
fast_check: "python -m unittest tests.test_forlond_details"
deep_check: "Street level 1757 west after scheduled bake"
review: {"reviewer": "freshplots", "model": "Codex", "day": "2027-01-01", "sha": "ac3acf8531", "verdict": "land", "check": ["test_forlond_details.py"], "remaining": "Scheduled bake, staged miniature and wall checks, then street-level views in storage/readings/havens-replace/review-1231/after-bake.txt", "source": "storage/readings/havens-replace/review-1231/second4.md and storage/jobs/havens-four-0101-runtime.log", "topic": {}, "recorded_by": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"}
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "House Kit Grey Havens"]
stage: "handed-over"
branch: "feat/havens-plots-join-0101@ac3acf8531"
worktree: "mume3d-havens-four-0101"
stage_note: "Pushed and reviewed. Godot street_row_smoke passed 29 checks on ac3acf8531. Targeted Python passed 37. Integration request bfb7a642b174 for joined gate and bake, verify post-bake views. No standalone bake."
assignment: {"session": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "name": "House Kit Grey Havens", "machine": "archalpha", "worktree": "mume3d-havens-four-0101", "branch": "feat/havens-plots-join-0101@ac3acf8531", "started": "2027-01-01T00:03:12Z"}
---

# FIX.2458 — Grey Havens: a rough wooden prop stands in and over the low wall west of Outdoor Meeting Grounds (1757)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 1757 facing west the notice board is readable from the paving, with no wood breaking through the parapet.
- One board and five benches remain, with the east and south ways clear. Preserve the tree and all other rooms.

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

## Seen 2026-12-31

Picture of the 1230e world (main 0.6.1, noon, 1757 eyes 270): dark timbers come through the face of the low wall west of the benches at three places, and a cross timber with two post heads stands above its top. Cause not examined; probably a prop of the room behind the wall set too near the shared side. Moving a placed prop would be a data change for the next planned bake. Found beside FIX.2259, not part of it. Picture: storage/rented/results/main-1231-011558-3980190/pics/near-1757.png

## Note 2026-12-31

Capture rooms: 1757 Room-specific freestanding meeting board on west paving, 6 m west of centre facing the benches. Preserve the paths and tree. Compare at eyes 270 after the scheduled bake.

## Note 2026-12-31

Delivery feat/havens-plots-clean-0101 @ cb0ed92228. The automatic council notice of 1757 stood on the west wall. An explicit east-facing board now stands clear of it. One local placement and one suppression, no generic change to any other town. All 7 tests in test_forlond_details pass. Fresh independent review in storage/readings/havens-replace/review-1231/second4.md. Verify after scheduled bake from 1757 west.

## Independent review 2027-01-01 · ac3acf8531 · freshplots

- reviewer: freshplots
- model: Codex
- day: 2027-01-01
- sha: ac3acf8531
- verdict: land
- check: test_forlond_details.py
- remaining: Scheduled bake, staged miniature and wall checks, then street-level views in storage/readings/havens-replace/review-1231/after-bake.txt
- source: storage/readings/havens-replace/review-1231/second4.md and storage/jobs/havens-four-0101-runtime.log
- recorded_by: 01a2ba48-15a0-7892-b09f-ea0ded9eaa7f

## Note 2027-01-01

Verified merge 254144e30b into integration/shared-bake-no-caverns-0101 on 1 January. This includes ac3acf8531. Main still 7905a77fa8. Before closing, check the matching staged miniature land and wall census, and compare the street-level captures in storage/readings/havens-replace/review-1231/after-bake.txt with storage/topics/havens-1810/landed-7905a77fa8/pics/.
