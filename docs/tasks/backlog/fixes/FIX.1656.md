---
id: "FIX.1656"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fixes"
verification: {"scenario": "A face cut into a hill has the kind of the land it is cut from"}
topic_plan: "self"
fast_check: "a rule test on a made-up hill with a cut plot"
deep_check: "pictures of 119733 and two other homes after the bake"
stage: "handed-over"
branch: "fix/1656-cut-face-land-kind-1224@187db44e355231781a9c40165fa755ca1deea97f"
worktree: "mume3d-bf-1656"
stage_note: "ready; needs a bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bug fixes", "machine": "archalpha", "worktree": "mume3d-bf-1656", "branch": "fix/1656-cut-face-land-kind-1224@187db44e355231781a9c40165fa755ca1deea97f", "started": "2026-12-24T20:49:23Z"}
implementers: ["Bug fixes", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "indemma-fixer subagent af03d05221198d6df"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "187db44e35", "verdict": "land", "check": ["test_frame_land.py", "frame_land_made_up_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-1656.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1656 — Clay-brown strip where a home is cut into a rock cliff (Fornost garden 119733)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A face cut into a hill has the kind of the land it is cut from: rock in rock, earth in earth.
- No room number in the rule; every home cut into a hill is counted before and after.

## Validation

- A rule test on a made-up hill with a cut plot; pictures of 119733 and two other such homes after the bake.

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

## Found on the pictures of FIX.1614, 24 December 2026

Request: found by House kit's cliff worker. Behind the garden 119733 a strip of the High Cliff is brown. The bake gives rock there, but the game cuts the hill at the garden's plot and colours the new face with the clay default (FAMILY_DEFAULT in frame_land.gd). Outcome: a face cut into a hill takes the kind of the land it is cut from. It reaches every home cut into a hill, so it needs before and after pictures of a few of them. Seen on a trial land, not on a bake: look again after the bake that carries FIX.1614.

## Independent review 2026-12-24 · 187db44e3552 · Bug fixes session (main), not the builder

- reviewer: Bug fixes session (main), not the builder
- day: 2026-12-24
- sha: 187db44e3552
- verdict: land
- check: test_frame_land.py
- remaining: After the bake: a look at 119733 west; low steps in rocky land turn from clay to rock in 26 of 622 frames
- source: storage/topics/bugfixing-1224b/1656-findings.md; three review rounds, 2026-12-24
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-24 · 187db44e3552 · Bug fixes session (main), not the builder

- reviewer: Bug fixes session (main), not the builder
- day: 2026-12-24
- sha: 187db44e3552
- verdict: land
- check: test_frame_land.py
- source: storage/topics/bugfixing-1224b/1656-findings.md; three review rounds, 2026-12-24
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-24

Look after the bake: the cliff west of garden 119733. The change reaches further than cut homes: low steps in rocky land turn from clay to rock in 26 of 622 frames (sandstone 1, ice 1). Tagged drops are unchanged. Not seen in the game yet.

## Independent review 2026-12-25 · 187db44e35 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 187db44e35
- verdict: land
- check: test_frame_land.py, frame_land_made_up_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1656.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
