---
id: "FIX.1997"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in a test and in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
track: "Bugfixing"
stage: "in-progress"
branch: "fix/2368-openings-bake-1230"
worktree: "mume3d-bf-2368"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2368", "branch": "fix/2368-openings-bake-1230", "started": "2026-12-30T08:23:04Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing", "Bugfixing laptop", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-30", "sha": "81d6d5a7837f", "verdict": "land", "check": ["test_underground_in_a_space.py"], "remaining": "Post-bake visual check of 111354, 111353, 111351, 111350; run tools/found_refresh.sh before baking.", "source": "<storage>/topics/bugfixing-1230/review-316.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.1997 — Underground rooms beside open land show a sky mixed with rock, or a black one
## Goal and scope

Outcome: an underground room beside open land shows the real sky at its opening, neither mixed with rock nor black.
Constraints: cured at the cause for every place it affects; no room list.

## Acceptance

- No room under rock shows a sky, black or mixed with rock, through its opening beside open land; the 24 rooms of the census are named before and after.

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

## Census 2026-12-27

Found while fixing FIX.1909 (group B: the room beside the opening stands in the same space and is drawn). Held unassigned by the lead of that work. Counted on fix/1909-outdoor-view-1226 @ 1e9fc95d50. 24 rooms under rock show a sky mixed with rock beside real land. Same mixing step FIX.1909 touched: MapLighting.through_mouth in target(); FIX.1909 bypasses it only for ways into another space and leaves these as they were. - 1499 Cave in the Tower Hills: north to 1498 - 1500 Cave in the Tower Hills: south to 1506 - 1507 Hidden Passage: north to 1506 - 7901 Square Niche: south to 7900 - 7912 Burial Cave: east to 7911 - 7917 Dark Tunnel: south to 7916 - 8139 Grand Entranceway: east to 119834 - 13761 Dusty Mine Tunnel: south to 13752 - 20478 Wellinghall: east to 20477 - 37498 Southern End: east to 37499 - 99972 Narrow Tunnel: east to 99973 - 111562 Subterranean Cataract: north to 111985 - 111612 End of a Narrow Shaft: west to 111606 - 111622 Shallow Cave: east to 111621 - 111866 Carved Hollow: east to 111861 - 112157 Shadowy Grotto: north to 112158 - 112221 Layered Alcove: south to 112220 - 113249 Humala's place of Pleasure: east to 113250 - 116197 Partially-collapsed Cavern: west to 116196 - 118027 Deep, Damp Cave in a Hillside: west to 118026 - 119742 The Pool of Remembrance: west to 119741 - 119854 Very Steep Passage: south to 6923 - 121961 Dark Cave: south to 121977 - 122007 Moist Tunnel: north to 121983 54 rooms under rock show a black sky beside a drawn open room (such as 77 and 81). Not the mixing step: they have no mouth share, so target() never mixes them; their sky is the underground colour. - 77 Entrance Hall: east to 85 - 81 Trader's Way: east to 17652 - 1125 Tunnel's End: north to 1124 - 2448 Bag End: south to 2447 - 3773 The Grand Hall of Red: south to 3769 - 4020 A Low, Damp Tunnel: down to 3852 - 4599 Crypts of a Citadel: south to 4598 - 5405 A Hollowed-out Ridge: up to 5406 - 5598 Tunnel: up to 5586 - 5811 Damp Cave: south to 5812 - 6851 Stone Tunnel: north to 6090 - 7909 Narrow Passage: north to 7908, south to 7913 - 9339 Damp Cave: west to 9340 - 11090 Watery Cave: south to 11091 - 11590 Tharbad's East Gate: east to 11591, west to 11592 - 11598 Tharbad's West Gate: east to 11597, west to 11599 - 13377 Flooded Channel: south to 13376 - 13379 Deluged Chute: south to 13380 - 13671 Beneath the Mountain Pass: west to 13532 - 14194 Chamber of the Mountaingate: north to 14195 - 15604 Under the Rejuvenated Bruinen: up to 15605 - 15699 Cellar: up to 15698 - 16258 In a Low-Roofed Cave: up to 16259 - 16512 At the Top of a Sloping Tunnel: up to 16513 - 17197 Underground Tunnel: up to 17198 - 17316 A Damp and Musty Secret Room: west to 2713 - 17881 The Pit: up to 2082 - 17930 The Crypt: west to 17929 - 21960 Underground Stream: north to 21959 - 37370 A Freezing Cave: north to 37371 - 60183 Underwater Cavern: up to 60182 - 66718 A Hidden Landing: north to 66719 - 77008 Snow Cave: up to 77009 - 96199 A Gory Cave: east to 96200 - 98065 A Small Cave: east to 98062 - 99342 In a Culvert: south to 99341 - 100838 Entrance to a Dreadful Cave: east to 6923 - 103988 Dark Tranquility: north to 103969 - 105603 Natural Staircase: up to 105604 - 105772 Hidden Entrance: up to 105771 - 109565 Below the Huge Tree: up to 109563 - 111116 In the Crypt: up to 111115 - 111194 The Summer Terrace: east to 111193 - 111354 Gruesome Feeding Cave: up to 111351 - 112162 Fungal Cavern: east to 112161 - 112397 Dark Swamp: east to 112394, south to 112394 - 115617 Foreboding Stairwell: up to 115618 - 117258 Escape Platform: up to 117257 - 118835 Covered Bridge over Loseithel: south to 118834 - 119386 Arched Tunnel: east to 117639 - 119477 In an Underground Spring: west to 119476 - 120717 Bottom of a Sinkhole: up to 120716 - 121537 Dirty Tunnel: up to 121513 - 122718 Western End of a Root-lined Tunnel: up to 122719

## Open: rooms one behind a cave mouth (2026-12-27)

fix/sky-1227 does not change them: a room without a way out itself keeps the mouth mix (through_mouth): 24% one room behind a mouth (91 rooms by the Bugfixing session's count, <storage> topic bugfixing-1224b/1997-findings.md), 70% in 2976, 18381 and 37498. Seen: 1501 west shows only rock, no sky; 7918 south a dark blue patch at the far end; 8137 east a dim blue-grey through the doorway. Do NOT turn them black. The lead makes their ticket.

## Independent review 2026-12-27 · e1d2e95a96 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-27
- sha: e1d2e95a96
- verdict: land
- check: outdoor_ways_rule_smoke
- remaining: 15 census rooms keep their own sky (4020 4599 11090 13377 13671 15604 37370 37498 60183 66718 100838 103988 111354 112397 119477); rooms one behind a cave mouth keep the mixed sky
- source: Claude subagent review; sky pictures 81 1499 545 6919 seen by the builder
- recorded_by: f84ba557-bd72-40c9-9e92-6ef8eaad1623

## Landed in part with 0.5.0 (2026-12-27)

Main da3e28cd31 holds 10ffdaaec3: 9 of the 24 census rooms cured. Left: 15 rooms keep their own sky (4020 4599 11090 13377 13671 15604 37370 37498 60183 66718 100838 103988 111354 112397 119477), and rooms one behind a cave mouth keep the mixed sky. Nobody works on it now.

## Independent review 2026-12-28 · e307059c8771 · indemma-reviewer-medium (fresh agent)

- reviewer: indemma-reviewer-medium (fresh agent)
- model: opus
- day: 2026-12-28
- sha: e307059c8771
- verdict: land
- check: outdoor_ways_rule_smoke, face_opening_smoke
- remaining: A part, the ticket stays open: 37498 east (open shaft in sight) and 111354 (open land all round, no wall for a dark); rooms one behind a mouth are FIX.2047
- source: <storage>/bugfix-1226/1909-rest-review.md
- recorded_by: 10f7a42d-e84c-480f-badb-09d29d66b32d

## Left after e307059c87 (part)

37498 east (open shaft in sight, keeps the mixed sky) and 111354 west (open land all round, no wall for a dark to stand behind).

## Independent review 2026-12-28 · 3f25bb513667 · fresh Opus subagent (join review)

- reviewer: fresh Opus subagent (join review)
- model: opus
- day: 2026-12-28
- sha: 3f25bb513667
- verdict: land
- check: outdoor_ways_rule_smoke, face_opening_smoke
- remaining: Part: 37498 east, 111354 west
- source: storage/bugfix-1226/1909-join-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Note 2026-12-28

The built part has landed (3f25bb5136 is in main). Left: 37498 east (open shaft in sight, keeps the mixed sky) and 111354 west (open land all round, no wall for a dark to stand behind). No code for them yet. Notes: storage/bugfix-1226 on arch (HANDOVER-2026-12-28.md).

## Decisions and evidence

30 Dec, Bugfixing: outdoor_ways_smoke was a stale test since FIX.2176, corrected on fix/1997-ways-smoke-1229 @ 7c56d1c657 (review 176). Room 37498 keeps its mixed sky, because its open shaft would show the full sky too. Room 111354: fix/1997-cave-sky-1229 @ 6a32eaddfd HELD: north and up are better, but west, into the cave, open sky shows and no mouth; find out first why the mouth is not seen there.

## Independent review 2026-12-30 · 7c56d1c657a7 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 7c56d1c657a7
- verdict: land
- check: outdoor_ways_smoke
- source: storage/topics/bugfixing-1224b/review-independent-176.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

30 Dec, Bugfixing on pictures (2372-sheet.png): the cure for 111354 on fix/1997-knob-mouth-1230 @ dd8ce867b3 is NOT taken. The mouth stands on the floor now, but alone in a room without walls, with the horizon on both sides. The real fault: this room under the land has no rock on its sides. For the next bake: closed sides, then the mouth in the west wall; the code is a start.

## Decision 2026-12-30 (Bugfixing)

111354 Gruesome Feeding Cave lies in the world's frame, where no kit wall is laid (the user, 2026-11-25: "no kit walls in the open world"), and its FOREST terrain keeps the cave shell off it: so it has no rock on three sides. Its words: cocoons "hang suspended from the ceiling or cling to the walls". By the user's rule of 2026-11-10, "default instance; underground always", it joins the cave of its neighbour 111353, which was done the same way (FEAT.212 step 2). Decided by Bugfixing from those words, not asked anew. Hand layer: a later bake, found refresh first. Branch fix/1997-closed-sides-bake-1230. Study: storage/topics/bugfixing-1230/1997-findings.md; 12931-12933 and 106145 only to be looked at.

## Note 2026-12-30

30 Dec, Bugfixing: 111354 stands in 111353's cave space by a hand line (place_by_hand, name spider-hatchery-1997), on fix/1997-closed-sides-bake-1230 @ 81d6d5a7837f5e37984b93e4358370785df37fae; landing gate PASSED, needs a bake. The room moves one cell to 577,-86,0, its own map cell inside the space; 1 of 30057 rooms differs. Not in the bake of 30 Dec 22:00; found.json must be refreshed (tools/found_refresh.sh) before the bake that takes it. Open: independent review, views from both ends (111354, 111353, 111351, 111350) after the bake.

## Independent review 2026-12-30 · 81d6d5a7837f · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-30
- sha: 81d6d5a7837f
- verdict: land
- check: test_underground_in_a_space.py
- remaining: Post-bake visual check of 111354, 111353, 111351, 111350; run tools/found_refresh.sh before baking.
- source: <storage>/topics/bugfixing-1230/review-316.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
