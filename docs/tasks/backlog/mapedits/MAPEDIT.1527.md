---
id: "MAPEDIT.1527"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Rivendell plan"
verification: {"measurement": "every ordinary way of the town meets in place and in height on the rented probe; no overlap and no lost line", "visual": "the bridge, the lane and the main way to the northern part drawn from the real applied sizes and heights"}
topic_plan: "self"
fast_check: "tests/test_rivendell_town_rules.py and tests/test_hand_exits_meet.py"
deep_check: "rented probe and the pictures"
stage: "in-progress"
branch: "feat/rivendell-town-plan-1224"
worktree: "mume3d-gatehouse-1574"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "Rivendell plan", "machine": "archalpha", "worktree": "mume3d-gatehouse-1574", "branch": "feat/rivendell-town-plan-1224", "started": "2026-12-24T14:06:43Z"}
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "Rivendell plan"]
review: {"reviewer": "claude-reviewer", "model": "claude-sonnet-5-5", "day": "2026-12-24", "sha": "4da3b460338f", "verdict": "land", "check": ["test_hand_exits_meet.py"], "remaining": "pictures after bake; ledge stairs own ticket; FIX.1672 open", "source": "<storage>/topics/feat-633/review-43/claude-1221/review-rivendell-hillside-1224.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
requests: []
dropped_requests: ["FEAT.633"]
---

# MAPEDIT.1527 — Rivendell town layout: the agreed plan of 24 Dec 2026 built as map edits

## Request

The user, 2026-12-24: "Rivendell layout is very complicated ... Please, go layer by layer, try to align anchors above each other, see which places are insde, which outside. How they all align and fit together"; "shrink the geometry of the city in all 3 dimensions"; on the plan: "I like your concept of rivendell."; "Override if needed. I only placed stuff as 3d exits suggested. Your imges suggest a much better view. though, i do not quite understand it yet. Please, go on".
Rooms / stable keys: the town (space:rivendell-2), its ledge (space:the-path-over-the-bruinen) and the miniatures hung on them; the plan is rivendell-plan-1224.md with its tables, in the review folder of FEAT.633 (storage/topics/feat-633/review-43/claude-1221/).
Expected result: the agreed plan, built as place_by_hand specs, one per set, branch feat/rivendell-town-plan-1224.

## Acceptance

- The seven sets of "The moves in order" are built, or each departure is named with the rule that stops it: fountain open (8047 half a cell), observatory 8058 a room of the town, trees over their feet, the bridge 1x1 over its water with three cells of path north of it (8036), the vineyard lane behind the house about 15 m over the courtyard with its homes, Naril's rooms, the northern part behind the house.
- Of the 12 unmet ways of the town (six pairs) only 101335-8020 may stay open; every other ordinary way meets in place and in height (105212-105219, 115621-105227, 8029-8030 are the pairs the plan promised to mend).
- Nothing overlaps on a storey, no home plot is taken twice, every upper room is carried, no hidden way or secret exit becomes visible; no edit outside Rivendell and its ledge.
- Pictures are drawn from the real sizes and heights, and no label claims what the data does not hold.
- The vineyard lane's rise: stated as built or as stopped by a named rule, with the highest rise possible.

## Validation

Capture rooms: 8035, 8036, 101332, 105212, 8047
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

## The ledge's place

The user, 2026-12-24: "What I dont quite understand is this area, the ledge below the house. I cannot figure out where it is on the game layout and why it belongs to the west of the bridge". The room texts (104152, 104154, 104156, 111186, 111189) put the ledge walk south of and below the house, ending west of the pier. The drawing west of the bridge is withdrawn; a new drawing goes to the user before anything is built.

## The raised lane

The user, 2026-12-24: "I like the idea of raising that ground. Please try to slope it. Try to find a solution for this." So the vineyard lane rises on sloped ground, no steps. On 8029 and 8030: "Not sure about 8029 and 8030. Make one an instance in the end? Which rooms its that?"; proposed instead: 8045 from six cells to four, waiting for the user's word.

## 8045 shortened

The user, 2026-12-24, asked whether 8045 goes from six cells to four: "Shorten". The fields, 8029, the falls path and the lane's east end move two cells west; 7987, 8030 and 8029 then touch; no instance.

## The ledge below the house, 2026-12-24

The user, asked whether to build the twelve ledge rooms (104152 to 111189, 111190, 113410) below the Graceful Terrace 104122: "Well, build it, I do not remember it, i haven't seen it and cannot find on the map. But it is likely an extension for the legendhomes." The Ranger's Quarters 8040 and the General Store 7992 get smaller for it. The map has no exit between the garden 111189 and the pier 7989: no way is drawn there.

## Independent review 2026-12-24 · 4da3b460338f · claude-reviewer

- reviewer: claude-reviewer
- model: claude-sonnet-5-5
- day: 2026-12-24
- sha: 4da3b460338f
- verdict: land
- check: test_hand_exits_meet.py
- remaining: pictures after bake; ledge stairs own ticket; FIX.1672 open
- source: <storage>/topics/feat-633/review-43/claude-1221/review-rivendell-hillside-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Request link 2026-12-24

FEAT.633 is the topic, not a request of its own; the user's words stand in MAPEDIT.1527 (requests none. dropped FEAT.633, which held requests of its own that are not settled there)

## Small overlap to look at after the bake

Guards' Office 114395 (hand place 394, -27.75, half a cell deep) reaches a quarter cell (4 m) into the Hunter's Guild 115621 north of it (394, -27, one cell). Computed from the hand data, not pictured. It is older than this plan: the same line stands on main since before December. Likely cure: 114395 at -28.0, so that the two touch; check its south neighbour 114396 and the Courtyard 8014 to its west first.
