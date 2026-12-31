---
id: "FIX.1937"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no bank stands before a kit wall that holds the drop, counted over the map"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "picture of 116587 west"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "69c149908fb0", "verdict": "land", "check": ["test_built_floor.py"], "remaining": "bake with pictures of 116587 west, 96001, 116597 west, 37443; side_draw_smoke and face_rows_smoke green on the bake", "source": "storage/topics/bugfixing-1224b/review-independent-67.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
track: "Bugfixing"
closed: "2026-12-31"
superseded_by: "FEAT.889"
---

# FIX.1937 — Moria 116587 west: the lava room's own bank stands as a dark panel before the wall, and the end of the bridge sticks through it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 116587 west the kit wall is seen, with no dark bank before it (the bridge's end is a ticket of its own).
- Every lava or water room whose bank stands before a kit wall is counted; it is levelled where the wall holds the drop over the whole side. A side with a gate or a part wall keeps its bank, which is the way up: 96690 north, 116587 north, 116587 south, 116597 west, 116597 east, 116602 south.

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

## Found

26 Dec with FIX.1754 (probe rays): 116587's own Ground/Lava and Ground/TerrainSurface bank stands 0.7 m before the kit wall (dark panel); the orange strip is the end of MapRoom_96671/Props/bridge_cross. Picture: storage/topics/bugfixing-1224b/seen-1754/before-after.jpg, bottom row. Next: count the lava and water rooms whose bank stands before a kit wall.

## Diagnosis, waits for FIX.1754

26 Dec: bank = built_lift (relief_maths.gd, WALL_REACH 1.0) lifts the lower room's floor the whole drop in the last unit before the wall; 7 sides in 4 lava rooms, 19 sides in dry built rooms. Bridge: bridge_cross takes the room's own length; 27 rooms, 6 arm ends without any way. Not cured. Notes 1937-findings.md. Build it on top of FIX.1754.

## State, 2026-12-26 evening

f24b597f25: the floor's bank before a wall that holds the drop is gone in the data (38 sides -> 0). The dark panel at 116587 west still stands in the picture: that side has wall pieces only at the higher floor until the 7s bake of FIX.1754 lays the lower course. Look again after that bake. Bridge end not changed.

## Independent review 2026-12-26 · be169b71ccfb · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: be169b71ccfb
- verdict: hold
- check: face_rows_smoke
- remaining: The drawn ground is baked by room_emit.gd without the rule.
- source: storage/topics/bugfixing-1224b/review-independent-38.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 8811b4be56a3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 8811b4be56a3
- verdict: hold
- check: walled_floor_smoke
- remaining: the bake step reaches into the runtime (architecture_smoke) and reads two more step files (test_bake_rules_page)
- source: storage/topics/bugfixing-1224b/review-independent-42.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decision 2026-12-27 (coordinator of the bug fixing session)

The version that decided the levels in step 8t is not landed: it reached into the runtime and read two more step files. New design: 7s hands on, as a store piece, how high an unbroken wall covers each room side; step 8 levels the relief; the client reads the same baked fact. A side with a house front counts as not holding. This also gives the far levels the level floors. Branch fix/1910-earth-wedge-1226 @ 8811b4be56 is kept for reference and must not be merged (its release note would come along).

## Independent review 2026-12-27 · 39051143a5c5 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 39051143a5c5
- verdict: hold
- check: test_wall_cover.py
- remaining: 96001: the secret ramp is lost once found; feet of holes, ladders and stairs in levelled rooms; bake, picture, gate
- source: storage/topics/bugfixing-1224b/review-independent-64.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 69c149908fb0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 69c149908fb0
- verdict: land
- check: test_built_floor.py
- remaining: bake with pictures of 116587 west, 96001, 116597 west, 37443; side_draw_smoke and face_rows_smoke green on the bake
- source: storage/topics/bugfixing-1224b/review-independent-67.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-29, Bugfixing: HELD OUT of the 13:00 bake; work kept on fix/1937-wall-holds-drop-1229. A trial bake showed: (1) 116587 west, the side this ticket was opened for, is not levelled (lift 4.6 before and after), cause not looked at; (2) 34378 west is levelled although a stair from 34341 climbs there, and the stair then ends under a ceiling (storage/topics/bugfixing-1224b/1228j-trial-sheet.png). 37 sides are levelled over the map, all joined to a neighbour at another height, so "no way through" cannot be the rule. Proposal: keep the bank where the room has no exit of its own over that side but a way comes in (exactly 34378 west and 113711 west). Dry count: joint-1228b-findings.md.

## Note 2026-12-31

31 Dec, D6: nothing built. Bank half is bake side; reviewed build on fix/1937-wall-cover-1227 conflicts with bake-1231 and is still held (34378 stair; 116587 west not levelled, lead: edge 96672:east|116587:west). Bridge end stays with FIX.2043.

## Note 2026-12-31

31 Dec: main 2081f0838b, 116587 west: still so, the bridge's end stands as a board before the wall over the lava (v1937.png, same run).

## Superseded 2026-12-31 by FEAT.889

Closed, not finished: the user, 2026-12-31, "CLose moria tickets, moria worker is on moria now". Moria's work is with session Moria (FEAT.889). The open points and readings above stay valid as input.
