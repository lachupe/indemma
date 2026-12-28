---
id: "MAPEDIT.1557"
kind: "mapedit"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
requests: ["4c30a988fe13ae1960a55d436d82e6b4"]
verification: {"visual": "Felak Mahal 22 and 25 read as one giant natural cavern: rough rock walls and a rock floor, no laid stone; stalactites and statues still there"}
topic_plan: "self"
fast_check: "tests/test_masonry_record.py"
deep_check: "capture of 22 and 25 after a bake"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "Open mapedit tickets"]
landed: "35d577867b4f 2026-12-27"
landed_work: "35d577867b4f"
review: {"reviewer": "independent review agent, second pass", "model": "opus", "day": "2026-12-27", "sha": "95b023287f", "verdict": "land", "check": ["test_readings_ceilings.py"], "remaining": "picture: seamless roof, six stalactites touching it, one altar, rock floor; the exact stalactite lines were taken back as the review advised", "source": "<storage>/topics/mapedits-1226/review-1538-1557-second.md", "topic": {}, "recorded_by": "0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "landed": "35d577867b4f 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1557 — Felak Mahal 22, 25: draw the giant natural cavern as natural rock, not dwarven walls and paving

## Request

Request: "Where s the giant natural cavern? :-/" (the user, 2026-12-26)
Rooms / stable keys: Felak Mahal 25 (mume:10701253), 22 (mume:5573316)
Expected result: both rooms read as one giant natural cavern: rough rock walls and a rock floor

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- Felak Mahal 22 and 25 have rough rock walls and a rock floor; no laid stone or paving.
- The gem stalactites, the statues of Mahal and the altar stand as before; the halls around keep their dwarven kit.

## Validation

Capture rooms: 25, 22
Use the reported camera for its room when available. Specify the relevant side and a view of the entire room.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: <the hand row this edit writes and the tool that owns it, e.g. room.hand_position: tools/place_by_hand.py>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Request and cause

The user, 2026-12-26 (request 4c30a988fe13ae1960a55d436d82e6b4), viewing Felak Mahal 25, camera heading 0, looking down 45.8, position 128, 14.82, 77.11: "Where s the giant natural cavern? :-/". The picture: laid pale stone walls with corner stones, a grey flagstone floor, three Mahal stalagmites, gem stalactites. The words of 22 and 25: "This giant natural cavern spreads out before you". Cause: ComplexRule.verdict() finds "carved" (said of the statues) before "natural cavern", so both keep the halls' dwarven kit; and in a complex whose people cut stone a proven cave would still be cut rock (ADR 0490, 3). 22 and 25 are the only rooms of a complex holding both words. Cure by ADR 0490, 6 and 9 and the current decisions: a natural cave inside a complex is stated natural by hand, as Gabil Felak is.

## Height, Fable's decision 2026-12-27 (user away)

ceiling_rise 6 and one shared ceiling_hall h22 for 22 and 25: walls about 6.3 m, roof about 9 m in the middle, kept in sight (no height is stated in the words; 20 is for ceilings lost in darkness). Nothing of the halls lies over the two rooms on any storey (baked layout read). The 3 + 3 gem stalactites hang from the roof by exact lines (they floated at 2.8 m); the second, word-made altar in 22 is taken out. For the picture: stalactites touch the rock and are seen; walls hide nothing; rock over the mouths to 23, 24, 26, 28; no step in the roof between 22 and 25; the rock floor not read as paving. The user may change the height.

## Independent review 2026-12-27 · 95b023287f · independent review agent, second pass

- reviewer: independent review agent, second pass
- model: opus
- day: 2026-12-27
- sha: 95b023287f
- verdict: land
- check: test_readings_ceilings.py
- remaining: picture: seamless roof, six stalactites touching it, one altar, rock floor; the exact stalactite lines were taken back as the review advised
- source: <storage>/topics/mapedits-1226/review-1538-1557-second.md
- recorded_by: 0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe

## Stalactites 2026-12-27

The exact ceiling lines were taken back: main's FIX.1787 (from_roof) already seats gem_stalactite on the roof. The earlier claim that they float is out of date. Changelog line to use: 'The giant cavern of Felak Mahal in the Blue Mountains is a high natural cavern of rough rock, and one altar stands in it.'

## Pictures before the bake 2026-12-27

Taken @ 642fcf5622 without a bake: the rooms look as before (laid stone, two altars, stalactites at the old height). The readings reach the game through the baked overlay, so neither the rock, the height nor the single altar can be judged before the package's bake. The pictures prove nothing about the change. Folder: storage/ticket-shots/mapedits-1557-1227/. Repeat the four views after the bake: 25 orbit 0 0.8 36 and 20 0.15 18, 22 orbit 0 0.6 30 and 340 0.15 18.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
