---
id: "FIX.1986"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The named sides read right in a picture and the same case is counted over the map"}
topic_plan: "self"
fast_check: "a unit test on the rule"
deep_check: "views before and after"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "7e46cf6b8a43", "verdict": "land", "check": ["test_post_foot.py"], "source": "storage/topics/bugfixing-1224b/review-independent-106.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "answers": "review 88: the ground rule of piece_footing.surface() no longer reads the slope between two heights as ground; pictures of 111188 and 111186 seen", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-bake-1229k@e54702266c1d35946b26b29a1982da910069d18c"
worktree: "mume3d-bf-1784"
stage_note: "trial bake and gate passed on the same tree; bake 13:00"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/bugfixing-bake-1229k@e54702266c1d35946b26b29a1982da910069d18c", "started": "2026-12-29T09:01:21Z"}
---

# FIX.1986 — Rivendell 111188 north: a corner pilaster of the room above hangs down in front of the door
## Goal and scope

Request: found by the bug fixing session on 2026-12-27 in the pictures of FIX.1921; no words of the user.
Outcome: no wall piece of an upper room reaches down into the room below or in front of a door.

## Acceptance

- 111188 north shows its door free, from inside and from outside.
- Corner pieces reaching below their own floor into another room are counted over the map; only wrong ones change.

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

The piece is Kit_7991_south__/Side_kit_house_parts_rivendell_corner, 1.3 x 6.7 x 1.3, from y -5.05 down to -11.75, 0.85 above the floor of 111188 and 2.55 below its own floor. Picture: storage/topics/bugfixing-1224b/seen-1921/sheet.png.

## Review 45, 2026-12-27

The FIX.1977 mark does not cure it: 7991 south has one single post at that corner. The lay has its foot at -0.56 and 4.37 high; the picture shows 2.55 under its floor and 6.7 high, so seat() probably draws a lone upper post down to the land. Start with that difference.

## Finding

2026-12-27: still so in main c7a5ea6b09, storage/topics/bugfixing-1224b/seen-main-c7a5/t1925-111188-0.png.

## Independent review 2026-12-27 · d2fa39f63c7d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: d2fa39f63c7d
- verdict: hold
- check: test_post_foot.py
- remaining: count the lower room's floor; never raise a foot above its own storey's ground beside the lower room
- source: storage/topics/bugfixing-1224b/review-independent-73.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · fba4ca331903 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: fba4ca331903
- verdict: hold
- check: test_post_foot.py
- remaining: 7991 south still hangs 2.4 to 2.8 into 111188 and 111186: open_ground() takes a 0.15 strip at the floor's edge for ground. Needs a rule for real ground, a test with the strip, pictures from inside.
- source: storage/topics/bugfixing-1224b/review-independent-88.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 7e46cf6b8a43 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 7e46cf6b8a43
- verdict: land
- check: test_post_foot.py
- source: storage/topics/bugfixing-1224b/review-independent-106.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- answers: review 88: the ground rule of piece_footing.surface() no longer reads the slope between two heights as ground; pictures of 111188 and 111186 seen
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
