---
id: "FIX.1675"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"visual": "a way down's opening lies inside its plate"}
topic_plan: "self"
fast_check: "a rule test of the front stairs' plate"
deep_check: "bake"
stage: "in-progress"
branch: "fix/1675-front-stairs-plates-1224"
worktree: "mume3d-bf-1675"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1675", "branch": "fix/1675-front-stairs-plates-1224", "started": "2026-12-24T22:48:37Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "b0b38a1bad", "verdict": "land", "check": ["test_front_stair_plates.py"], "source": "storage/topics/bugfixing-1224b/review-independent-1675.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1675 — Front stairs: 299 of 373 ways down with a plate have their opening outside it, because the layout step writes them without fitting a plate
## Goal and scope

Request: found by the review of FIX.1674, 2026-12-24 (storage/topics/bugfixing-1223/review-1674.md); not asked for by the user.
Outcome: a front stairs way down stands with its opening inside its plate, fitted by the same rule as every other way.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The 299 of 373 front-stairs "down" rows whose opening lies outside their plate are counted again after the bake that carries FIX.906 and FIX.1674, then come to 0 or each remaining one is named with its reason.
- 105508, 113746 and 5926 (5.52, 4.97 and 9.26 m outside) are inside; what each moved stair does to its other end is checked.

What is known: bake/layout_rooms/front_stairs.py (step 3l) writes front_stairs.json; no row carries plate_fit, and placed_ways.records() takes the row verbatim. Mostly one-cell rooms. Not yet known: whether the opening shows wrong in the game or only the record does; look at that first.

## Validation

- A rule test of the front stairs' plate, red without the fix; the whole-map count before and after.

Capture rooms: 105508, 113746, 5926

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

## Review 2026-12-24: hold

Commit 6a3098d926 must not land: it moves the stair, and ADR 0497 says a front stair never moves, its plate is made where it stands. Cause (worker's reading, checked against planes_faces.json): 281 of the 292 ways down outside their plate are rooms the planes stage lists in front_stairs_unheld (307). front_stairs.inside_block() keeps the stair 0.5 m inside the room's rectangle, but the plate runs only between the block's points and is eased at the corners, so the core cannot reach a stair in the corner; census: the block bound alone refuses 182. Two cures: (A) flat ground reaches the stair past the block bound, as the user chose for stairs at a face (FIX.977), which changes ADR 0497's bounds; (B) the layout step places the stair where a plate can hold it, median move 4.25 m (estimate, land and other cores ignored). 68 of the unheld ways down have no door. Pictures of 113746, 5926 and 105508 on main are queued to see whether it shows; then the user is asked A or B. Findings: storage/topics/bugfixing-1224b/1675-findings.md, 1675-census.json.

## Pictures of main 220527f020, 2026-12-25

It shows in the game: storage/topics/bugfixing-1224b/1675-crops.png (whole pictures 1675-sheet.png). 113746 Ruined Farmhouse: the trapdoor's frame lies tilted on the grass outside the house, no hole in it, grass through the middle. 5926 Secluded Valley: the shaft is open, its frame lies askew on the slope. 105508 Overgrown Courtyard: a plain blue-grey slab stands a little off the ground between boulders. Not known: whether 113746's missing hole has the same cause as the missing plate; the fixer must show it. For the user: (A) the flat ground reaches the stair, or (B) the stair moves inward.

## The user's decision 2026-12-25

Asked: should the flat ground reach out to the stairs (recommended, as chosen for stairs at a cliff face, FIX.977) or should the stairs move inward by about 4 metres? The user: 'yes', taken as the recommended choice: the flat ground reaches out to the stair, the stair stays. It widens ADR 0497's block bound for a stair not at a face: a new or revised ADR goes with the code.

## Note 2026-12-25

Built 2026-12-25: fix/1675-front-stairs-plates-1224 @ 7d3714a1d3, landing gate PASSED, needs a bake. Of the rooms with front stairs 169 hold them on their flat ground (23 before), 155 still do not (land too steep, another room, a face or water beside). At-face rooms unchanged (16 of 16). Pictures after the bake: 110858, 118248, 110471, 2297, 120395. ADR draft revising 0497: storage/topics/bugfixing-1224b/1675-adr-draft.md. In independent review.

## Independent review 2026-12-25 · 7d3714a1d3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 7d3714a1d3
- verdict: land
- check: test_front_stair_plates.py
- source: storage/topics/bugfixing-1224b/review-independent-1675.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · b0b38a1bad · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b0b38a1bad
- verdict: land
- check: test_front_stair_plates.py
- source: storage/topics/bugfixing-1224b/review-independent-1675.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
