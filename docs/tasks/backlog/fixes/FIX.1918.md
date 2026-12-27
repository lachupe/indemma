---
id: "FIX.1918"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Tharbad from above and from the north shows no step in the land round it, and the sunk rooms are still seen, by pictures before and after"}
topic_plan: "self"
fast_check: "test_frame_land.py"
deep_check: "pictures of Tharbad, Bree and the sunk rooms"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f236545866e1 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "5274f166b24c", "verdict": "land", "check": ["test_frame_land.py"], "remaining": "after the bake look at grey-havens west, valinor, a-watery-cave, dunland's deep points", "source": "storage/topics/bugfixing-1224b/review-independent-29.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: after the bake look at grey-havens west, valinor, a-watery-cave, dunland's deep points; a review of what landed (35 commit(s) with changes after the judged 5274f166b24c) \u00b7 planned: scenario \u00b7 Tharbad from above and from the north shows no step in the land round it, and the sunk rooms are still seen, by pictures before and after"
---

# FIX.1918 — The land round a city falls to the river's level on every side, so a dark zigzag bank runs through the field north of Tharbad
## Goal and scope

Request: found with FIX.1774 (left furrow north of Tharbad).
Outcome: open country round an instance keeps the level of the open rooms it borders; low hidden rooms and water beds do not pull it down.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The outer land follows the dry room it borders on each side, not one level for the whole frame; only water keeps the frame's low base. A test holds this rule. No frame has more dry rooms lying under the outer land than before, or each is named with its reason.
- North of Tharbad (space:tharbad) the field runs on level, without the dark zigzag step; the river keeps its cut and its banks inside and out.
- The far land's level follows the dry border; only the water's strip runs on at the water's level, with no dry sheet over a river or the sea.
- Every frame whose outer land changes is listed with old and new level; Dunland keeps its slope down to its low open rooms.
- Pictures before and after: Tharbad from above and from the north, dunland, moria, rivendell-2, ost-in-edhil, the-grey-havens, bree.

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

## Decisions and evidence

Left furrow of FIX.1774 (1774-findings.md): the north edge of space:tharbad's flat table; past the spread the land terraces from 0 to the frame's lowest level (-3.1, the river) on every side, also where no river is. No words name a ditch. The rule holds for every frame, so first count: how many frames, on which sides the frame's edge lies lower than the world's land beside it.

## Survey and decision

Survey 2026-12-26 (nothing built): of 408 frames compared, 38 have their outer land 1 or more below the way in, 35 set by the lowest room's floor, 3 by water; at 9 frames the client's far plane falls further than its usual 1.0. Two owners: bake/side_pieces/frame_land.py (one base = the lowest floor, for all sides) and frame_land.gd far_level() (the single lowest border point). Tharbad: the underwater room 11600 at -4.6 gives -3.12 on every side. Decided by Bugfixing: NOT 'never below the entrance' (it would wall in frames that slope down to real low places, Dunland), but: only dry rooms open to the sky set the level. The user gets a look at the pictures. Pictures: storage/rented/results/fix-1774-bree-fronts-gate-hut-1226-1226-163316-170872/pics (tharbad-in, tharbad-in-north, dunland-in).

## Survey and decision

Corrected 2026-12-26: the rule 'only dry rooms open to the sky set the level' is DROPPED. Simulated over 619 frames it leaves Tharbad's step (the river bank sets -3.1) and makes 26 of 27 changed frames worse. Next: no single level per frame, the land follows each bordering dry room (t1918/variant.py: 65 frames change); it is built only if the same count finds no frame worse. Tables: storage/topics/bugfixing-1224b/1918-findings.md, t1918/table.txt.

## Independent review 2026-12-26 · c62371a849ef · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: c62371a849ef
- verdict: hold
- check: test_frame_land.py
- remaining: facts rows frame.land_height and frame.far_plane state the old rule; an unused variable in the smoke; pictures of the cured state
- source: storage/topics/bugfixing-1224b/review-independent-27.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 5274f166b24c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 5274f166b24c
- verdict: land
- check: test_frame_land.py
- remaining: after the bake look at grey-havens west, valinor, a-watery-cave, dunland's deep points
- source: storage/topics/bugfixing-1224b/review-independent-29.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
