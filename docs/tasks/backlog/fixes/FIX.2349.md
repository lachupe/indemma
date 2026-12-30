---
id: "FIX.2349"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "Things measured against a rough cave ceiling meet the rock as it is drawn"}
topic_plan: "self"
fast_check: "ceilings_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59"
worktree: "mume3d-bf-1784"
stage_note: "In the no-bake branch, landing gate green; PLEASE LAND sent 2026-12-30"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59", "started": "2026-12-30T02:09:15Z"}
---

# FIX.2349 — Rock ceilings are told up to a third of a metre away from where they are drawn
## Goal and scope

Request: found while curing FIX.2338, measured 2026-12-29 (storage/topics/bugfixing-1224b/2338-findings.md); not reported by a player.
Outcome: what hangs from or stands up to a rock ceiling meets the rock that is drawn.
Depends on: FIX.2338
Constraints: room_ceiling.gd: height_over() answers the exact rock_height() curve; build_rock() draws flat triangles between samples of it on a 10x10 grid (16 with crags). The bound of 0.25 m in ceilings_smoke is not raised.

## Acceptance

- Told against drawn, worst point: 37756 0.326, 37323 0.253, 42147 0.192 before; at most 0.25 after.
- ROCK is back in heights_under_the_drawn of ceilings_smoke at 0.25.
- A room on sloping ground is measured too: the test map has no ground records, so the lift (straight 4 m pieces drawn, exact curve told) was never measured.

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

## Independent review 2026-12-30 · 44cfb23dfbbe · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 44cfb23dfbbe
- verdict: land
- check: ceilings_smoke
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
