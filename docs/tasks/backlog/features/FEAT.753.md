---
id: "FEAT.753"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"judgement": "a reader and the user accept the sample pictures of the orc gate, walk and tower"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_model_stand_ins tests.test_assets_tool tests.test_house_pack"
deep_check: "sample pictures judged"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/dol-guldur-camp-1224"
worktree: "mume3d-dol-guldur"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-dol-guldur", "branch": "feat/dol-guldur-camp-1224", "started": "2026-12-24T09:35:09Z"}
---

# FEAT.753 — The orc camp before Dol Guldur on the house kit: palisade, gate, guard towers, barracks, huts
## Goal and scope

Request: the user, 2026-12-24: "Oh and one more session on the dol guldurs settlement!" (see Request below).
Outcome: the orc camp (rooms 115477-115539, 115556-115558, 115560, 115605, 115620, 116615) drawn from one orc family of house-kit parts, the palisade as one closed line with its gate and walk, guard towers with their storeys. Excludes the tunnels 115540-115546 and the fortress. First a plan and one built sample for judging.
Depends on: none
Constraints: house kit track (docs/plan/house-kit-track.md); no arch anywhere; hidden room 115605 stays hidden; no bake by workers.

Fact and owner: none new; the parts table and materials stay with the house kit.

## Acceptance

- A plan per room exists (quote, today, shall, part, bake) in the topic notes.
- The sample (south gate, walk over it, one guard tower) is built from orc family parts and shown in the game's light in a picture run, for a person to judge.
- Existing houses, Bree's line and the stand-in tests are unchanged (test_model_stand_ins, test_assets_tool, test_house_pack pass).

## Validation

Judgement of the sample pictures by a reader and the user; Python tests test_model_stand_ins.py, test_assets_tool.py, test_house_pack.py.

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

## Request, 2026-12-24

The user, 2026-12-24, to House kit: "Start 2 parallel sessions on lorien city and vale city (near beorn) / Oh and one more session on the dol guldurs settlement!" Place: rooms 115477 to 115560, 115605, 115620, 116615. Branch feat/dol-guldur-camp-1224.

## The user on the surroundings, 2026-12-24

"Surrounding terrain must be forest etc": the camp stands in dark forest, in the sample and in the game: trees, undergrowth, stumps and mud up to a cleared strip before the stockade, by the room texts.

## Round 4, 2026-12-24

Sample on feat/dol-guldur-camp-1224 @ 9c31e58e73, nothing placed; waits for the user's look. Must not be baked without FEAT.769.

## The user's answer, 24 December: build the orc camp

Asked whether the Dol Guldur orc camp looks right to build: > In general, yes. Exit out, first screenshot - there is a square model, didnt load fully? The first picture is today's game, 115477 looking out: the two plain orange-brown boxes are to be explained and must be gone with the new gate.

## House kit, 2026-12-24: parked at a clean point

feat/dol-guldur-camp-1224 @ 3afbb47783. Camp stated for 29 rooms, Python checks only; no Godot run, no picture. Parked until the outdoor places' turn (user's order of places). Before landing the user decides: the five approach rooms now stand south of the gate, which changes the layout of MAPEDIT.994.

## Dol Guldur details, slice 1 (28 Dec 2026)

Branch feat/dol-guldur-details-1228: 178 hand prop rows in 47 rooms of the camp, tunnels and fortress, and one cave rule so basalt-column and water-worn rock hangs the stalactites its words name (29 rooms, 20 of them here). Independent review: land, keep the ticket open (this slice builds no palisade, gate or tower). All 329 rooms were read against their words; ranked findings, slices and the model request list: storage/topics/dol-guldur-1228/FINDINGS.md. Next: carved rock walls (need the found run), small chambers' width, cave stairs, camp buildings from feat/dol-guldur-camp-1224 (after FEAT.769). The approach rooms 115248-115252 already stand on main where the camp branch puts them (FEAT.776).

## Dol Guldur widths, ramp and cut walls, 2026-12-28

Dol Guldur, 28 December, handed over for the bake after nb5. feat/dol-guldur-widths-1228 @ 27dbde2cb8: caves take the size their own words say, 215 rooms over the whole map, 12 in Dol Guldur. feat/dol-guldur-carved-1228 @ 6ac2faf23a: the lake ledge's ramp at 115877; cut rock walls for 115690, 115914, 115925, 115927, 115982, 115987, shown only once the found run has recorded them. Slice 1 (tools, rubble and small things) is in nb5. Both gated and independently reviewed; nothing seen in the game. Still open here: the camp's buildings, after the forest ring (FEAT.769). The ticket stays open.
