---
id: "FIX.1455"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At 11781 west and 2162 east the room's floor holds its level up to the side's line"}
topic_plan: "self"
fast_check: "A made-up rule test of the land rule that lowers the land inside the room"
deep_check: "11781 west and 2162 east after a bake and on pictures"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Rim level 1455", "Tickets Verification"]
landed: "ffb5d83bffc7 2027-01-01"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "8d263500d1", "verdict": "land", "check": ["test_rim_level.py"], "source": "<storage>/topics/bugfixing-1230/review-350.md", "held_by": ["Reviews (Antigravity)"], "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "ffb5d83bffc7 2027-01-01"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.1455 — The land falls away inside the room before the side's line at 11781 west and 2162 east
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 11781 west and 2162 east the room's floor holds its level up to the side's line, so a course on the rim can show.
- The drop beyond the side stays: the land past the line (no room is across either side) keeps its lower level.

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

## Found 2026-12-22 (Big Stabilization)

Found with FIX.1350: the drop starts inside the room, so no course can stand on its rim. Owner: the land stage.

## Diagnosis 2026-12-24 (from code and shipped data; no bake, no pictures)

Both sides have no room across. Two rules centre such a drop's slope on the side line, so half of it lies inside the room:

- `bake/surface/surface_plates.py` plate_rule(): the flat plate's radius is `HALF - (drop / G[class]) / 2`, within R_MIN..R0, at least MOB_RING. Hills: at most 4.5 of the 8 units to the line. 2162 east (floor 12.19, land beyond 8.4) gives about 3.8; 11781 west (floor 7.45, beyond -0.3) gives 3.0.
- `bake/land/fine.py` side_kinds() and fine_field(): a side with no room across is never a cliff, so it gets a 4-unit ramp inside the block toward the mid height `(floor + land beyond) / 2`.

Shipped `height_fine.bin`, units inside the line:

- 2162 east: 12.0 at 7, about 11 at 5, 9.7 at 3, 8.5 at 1 (beyond 8.4). The fine ramp alone would give 10.7 at 1; the planes solve between the plate's edge and the land beyond lowers it further.
- 11781 west: 7.2 at 3, 4.6 at 1 (beyond -0.3). The fine ramp predicts 4.35 plus detail at 1; which pass writes the exact point is not proven without a bake.

So the land stage is only half of it: the planes stage's plate ends inside the room too. Neither rule is a slip: changing either moves the foot of the drop outward, and changing it for every drop redraws the land all over the map. No code changed.

## Question for the user

- At 11781 west and 2162 east the ground starts falling 3 to 7 units inside the room, because a drop's slope is spread half inside the room and half beyond it. Should a side that has a rim you placed by hand keep the room level up to the line, with the whole (steeper) drop beyond it (suggested: only those sides change); or should every drop with no room beyond do that (redraws much of the map); or leave the slope as it is and drop the rock course there?

## Answer 2026-12-24

The user answered "a" (A, recommended) to: "Rock edges at 11781 west and 2162 east: the ground starts sliding down inside the room, so the rock course on that edge has nothing level to stand on. A (recommended): on edges where you placed the rim by hand, keep the room level up to the edge and drop more steeply beyond it. B: do that for every such drop. C: leave the slope and remove the rock course." Scope: sides with a hand-placed rim only.

## Built 2026-12-24

Branch fix/1455-rim-level-1224 @ ab11f5d626, pushed, not handed over. Which pass writes the outer point (settled from code and shipped data): the planes solve. tile_laying.Land.lay() replaces the stamped grid over a tile core, so the fine stamp ramp (fine_field) does not decide these points; fine.py is unchanged. Correction to the Diagnosis: 11781 west does have a room across (water, 11262 The Greyflood); planes_faces.json names the hill face 11262-11781, and its held band puts 4.59 at 1 unit inside the line. So at 11781 the cause was the face band, not the plate radius. 2162 east has no room across (free membrane solve). Changed: bake/planes/rim_level.py holds, on sides of side_hand.rim_sides() (hand line that stands a thing on the edge, or a face line way down; drop at least 1.5), the upper room from its middle to the line at its plane; with no room across, the points 3 and 5 units past the line at the land own level. The plate radius is unchanged. 80 hand sides in 60 rooms are candidates (only those with a drop move). Unrun: tests (new tests/test_rim_level.py included), gate, Godot, bake, pictures, review. Wakes steps 5 (planes tiles) and 7s and what follows them. To look at after a bake: 11781 west and 2162 east (floor level to the line, course on the rim, land beyond still low), corners of those sides, and other hand rock or cliff-down sides for a too sharp step. planes_region.py was already over its size allowance and grows by 3 lines.

## Note 2026-12-30

On main dd87acf460: at 2162 east the wall stands on its line; at 11781 west the land still falls away inside the room, and a black hole shows in the bank. The branch fix/1455-rim-level-1224 (the user's answer a, 24 Dec) never landed: update it to today's main for the next bake.

## Note 2026-12-31

31 Dec: main 2081f0838b, 11781 west: still so, a black-walled pit in the bank (v1455a.png, same run); 2162 east stands on its line. The user's answer a is being brought to the next bake by D7, fix/rims-covers-bake-1231.

## Independent review 2026-12-31 · 82f81553d2 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 82f81553d2
- verdict: hold
- check: test_rim_level.py
- source: <storage>/topics/bugfixing-1230/review-347.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 8d263500d1 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 8d263500d1
- verdict: land
- check: test_rim_level.py
- source: <storage>/topics/bugfixing-1230/review-350.md
- held_by: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
