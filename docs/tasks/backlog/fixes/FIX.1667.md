---
id: "FIX.1667"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "No sun-lit strip on the floor of a roofed room; rooms open to the sky keep their sun"}
topic_plan: "self"
fast_check: "a ceiling smoke that is red without the fix"
deep_check: "pictures of the elven hall of FEAT.748 before and after"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "d2efcd3de7", "verdict": "land", "check": ["room_shade_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-1667.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-ready-1225@d2efcd3de7"
worktree: "mume3d-bf-1667"
stage_note: "in the joint branch for Bake's night bake of 12-25; reviewed LAND, landing gate PASSED"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1667", "branch": "fix/bugfixing-ready-1225@d2efcd3de7", "started": "2026-12-25T03:06:26Z"}
---

# FIX.1667 — Dark strip on the floor along a wall in roofed rooms: the sun seems to shine through the ceiling
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The floor of a roofed room shows no sun-lit area and no straight shadow strip of a wall, also while the ceiling is hidden for the camera.
- A room open to the sky keeps its sun and its shadows.
- The extra shadow draws of a roofed town block are stated.

## Validation

- A ceiling smoke that is red without the fix; one picture before and after of the elven hall of FEAT.748.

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

## Seen and first lead, 2026-12-24

House kit saw it in the pictures of FEAT.748 (elven hall, views e1n, e1s, e1top, e1top2, e1low): a dark strip about 2 m wide on the floor along one wall, with a straight edge parallel to it; it keeps its place when the camera moves. Unproven lead: the ceiling casts no shadow (room_ceiling.gd build() calls DrawReach.none) while the walls do, so the sun lights the floor of a roofed room and the wall's shadow is the strip. Test: one picture with the sun off, one with the ceiling casting shadows only. The cure reaches every roofed room, so it needs its own look and cost measure.

## Judged 2026-12-25 by the session that ran the worker

Bugfixing read the whole diff of 8741807a34 and would land it once tests/room_shade_smoke.gd.uid (written by Godot, being fetched) is committed and the landing gate passes. A roofed room flagged NO_SUNDEATH gets one shadow-only sheet over its footprint (1,103 rooms; the user: 1496 is covered enough that trolls do not sun-die, roofed rooms differ). 720 roofed rooms without the flag stay as they are. New smoke red without the rule; buildings_smoke and upper_storey_town_smoke fail with the same 30 and 2 lines as main 220527f020. Pictures of 1496 before and after: storage/topics/bugfixing-1224b/1667-before-after.png. At landing use one changelog line: 'Rooms with a whole roof no longer show a dark strip of shadow on the floor.' An independent review is still missing. No bake.

## Independent review 2026-12-25 · d2efcd3de7 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: d2efcd3de7
- verdict: land
- check: room_shade_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1667.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-25

FIX.1667's cost in Bree (the shadow-only sheet over roofed rooms), rented machine, d2efcd3de7: 60 sheets stand round the Prancing Pony (117078, 117079) and the street (117089); hiding them saves 8 to 9 draw calls of 709 to 844 (about 1 %), some 30 of about 300,000 to 430,000 shadow triangles. GPU time: 0.01 ms in the one steady pair (117089, shadows off for the sheets); the other pairs scatter by 1 to 2 ms both ways, also between two runs without any change, so they say nothing. Measured on an RTX 5070 Ti on a busy machine, not on a small laptop GPU. Log: storage/topics/bugfixing-1224b/cost-1667.log.
