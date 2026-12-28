---
id: "FIX.1655"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "ac240ec46650 2026-12-25"
review: {"reviewer": "reviewer", "model": "claude-sonnet-5-5", "day": "2026-12-24", "sha": "a76d708ed67c", "verdict": "land", "check": ["way_openings_smoke", "architecture_smoke"], "source": "review of git diff a163bd1d96 HEAD", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "landed": "ac240ec46650 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1655 — Michel Delving: the hidden way down lies as a big flat door before the Mathom-house
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Note 2026-12-24

The user, 2026-12-24, on the picture of 17700: "This last screenshit shows some strange door, lioking like outside of the house. Align with house kit session, may be it should take over". Seen: a flat grey-blue slab with a down arrow, about a third of the house front wide, on the ground against the pavement of The Mathom-house 17700. Read from the map: 1880 Michel Delving has a hidden door down to 3306 (space michel-delving-tunnels, portal at 134,-87, icon cave, 0.313 x 0.313), so the slab is taken to be that way`s closed lid; which code draws it was not traced. Other faults on the same picture: grass and gravel are the floor inside the house; its pavement breaks where the land rises on the east. Words of 17700: "To the south a few steps lead up to a door", shelves, a stand, paintings; of 1880: dwellings mostly built in stone, some carved out of the ground. Pictures: <storage>/topics/sheet-speckle-1467/door-17700.png (brightened), line-fix.png.

## Taken by House kit (24 Dec)

House kit takes it whole, as the first place of the hobbit batch (census A10/A11): the slab of 1880 down, the floor, the pavement, and the look (1880: dwellings "built in stone", the largest "a whitewashed stone-building with a carved oak door"; the picture shows plank walls).

## Independent review 2026-12-24 · ac240ec46650 · claude-1221

- reviewer: claude-1221
- model: claude-sonnet-5-5
- day: 2026-12-24
- sha: ac240ec46650
- verdict: hold
- check: house_floor_map_smoke, test_way_kinds.py, test_way_shapes.py, test_edges_door_look.py
- remaining: slab still drawn, needs bake; acceptance empty; bake hand-over lists missing; 760 bank needs sign-off; frame cost unmeasured
- source: <storage>/topics/feat-633/review-43/claude-1221/review-1655-1224.md
- holders: claude-1221
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Goal, acceptance, validation (24 Dec, House kit)

Goal: Michel Delving's Mathom-house 17700 and the hobbit houses on a slope: the floor inside whole with no sky at its edge, the pavement unbroken, and no grey slab with a down arrow before the house. Decided by House kit's lead 24 Dec: the branch lands now as code (floors, footing, pavement need no bake); the slab's lid in 1880 changes with the next bake, so the ticket stays open (needs-verification after that bake). The earth bank inside 760, 707, 776 is accepted: these houses are dug into a slope. Acceptance, now: floor whole and no sky at its edge in 17700, 760, 707 (tests/house_floor_map_smoke.gd on the test machine). Acceptance, after the next bake: no grey slab with an arrow before the Mathom-house (the lid in 1880 reads as planks, the way opens as wide as its lid); a picture of 17700 from the south. Validation: tests/house_floor_map_smoke.gd, tests/way_openings_smoke.gd, tests/test_way_kinds.py, tests/test_way_shapes.py, tests/test_edges_door_look.py; bake hand-over lists in docs/contracts/bake-rules.md rule 5.18. Open, not done: a wall board hanging in the bank in 760 (and any wall piece the bank covers) is still drawn. No code knows the bank where wall pieces are placed (the bank is land, the board is a baked wall piece), so a rule is not small; left for House kit. Frame cost is not measured (land_edge is 128 view_ground calls per entry).

## Independent review 2026-12-24 · a163bd1d965d · claude-1221

- reviewer: claude-1221
- model: claude-sonnet-5-5
- day: 2026-12-24
- sha: a163bd1d965d
- verdict: land
- check: house_floor_map_smoke, test_way_kinds.py, test_way_shapes.py, test_edges_door_look.py, way_openings_smoke
- remaining: slab lid changes at next bake, verify then; wall board in 760 bank open; frame cost unmeasured
- source: <storage>/topics/feat-633/review-43/claude-1221/review-1655-1224-b.md
- held_by: claude-1221
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Capture rooms (House kit, 2026-12-24)

Capture rooms: 17700, 1880, 760, 707

## Independent review 2026-12-24 · a76d708ed67c · reviewer

- reviewer: reviewer
- model: claude-sonnet-5-5
- day: 2026-12-24
- sha: a76d708ed67c
- verdict: land
- check: way_openings_smoke, architecture_smoke
- source: review of git diff a163bd1d96 HEAD
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Main and verification, 26 Dec

Needs verification. The Michel Delving hatch, house floor and lane changes landed on main at 890c0854e2 and 07fd40386c with follow-ups through a76d708ed6. Their earlier branch copies are also in the village history. Still need the baked Mathom-house entrance and floor check, bank review and frame cost recorded above.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
