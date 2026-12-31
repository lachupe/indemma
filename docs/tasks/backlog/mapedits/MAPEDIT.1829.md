---
id: "MAPEDIT.1829"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "mume-4e"
review: {"reviewer": "fresh reviewer (subagent)", "model": "opus", "day": "2026-12-31", "sha": "22fbeba30d3b", "verdict": "land", "check": ["test_laid_ground.py", "test_side_takers.py", "test_fornost_small.py"], "source": "storage/topics/fornost-balance-1230/REVIEW-bake.md", "topic": {}, "recorded_by": "e4b69b55-4dc7-5f60-b18e-8d2b4be949ba"}
verification: {"visual": "3373 and 116642 after the bake: town, hill and castle as in the round 6 pictures, ledges kept, road to the gate, nothing hanging"}
topic_plan: "self"
fast_check: "tests/test_laid_ground.py"
deep_check: "tests/test_fornost_small.py on the baked land"
implementers: ["MAPEDIT.1829 session's worker", "e4b69b55-4dc7-5f60-b18e-8d2b4be949ba", "mume-4e"]
stage: "handed-over"
branch: "feat/fornost-balance-1230@3177f08878"
worktree: "mume3d-fornost-trial-1230"
stage_note: "waits for the next planned bake; contains FEAT.733"
assignment: {"session": "e4b69b55-4dc7-5f60-b18e-8d2b4be949ba", "name": "mume-4e", "machine": "archalpha", "worktree": "mume3d-fornost-trial-1230", "branch": "feat/fornost-balance-1230@3177f08878", "started": "2026-12-31T08:35:20Z"}
---

# MAPEDIT.1829 — Fornost from outside: hill, tower and town rebalanced into one picture

## Request

Request: the user's words are under Request 2026-12-30 and Feedback 2026-12-31 below.
Rooms / stable keys: 116642 Stony Hill, 116754 Isolated Rocky Hill, 116753, 3373 and 116671 (no room moves, no floor changes)
Expected result: Fornost's town, hill, castle and ruins on the open map in one scale, as in the round 6 pictures.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- From the gate road (3373) and from the south (116642) the town, the hill and the castle look as in storage/topics/fornost-balance-1230/round6; the hill keeps its ledges, the road reaches the gate, no part hangs in the air, the slope behind the north wall stays as it was.

## Validation

Capture rooms: 3373, 116642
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

## Request 2026-12-30

The user: "Fornost looks like childs toy. And the trees and huge tower to the west do not make it any better. I am not sure how to fix it." On the proposal of 20 to 25 larger town houses that no longer match the real ones one to one, the ruins at about half, the tower kept at about 5, no trees between town and castle, stone surface: "In theory we just need to rebalance the hill, the tower and the city size. May be shift the hill a bit to the west, to make it count. Well, try th etrial". Follows MAPEDIT.1726. A trial first, no bake: brief and notes in storage/topics/fornost-balance-1230, branch feat/fornost-balance-1230. The user looks at the pictures before anything goes to a planned bake.

## Feedback 2026-12-31

The user, on the round 4 trial pictures: "The city could take more space to the east. Possibly also scale the city room, Looks for the ratio of houses, gate towers and the old tower and the hill. Then scale the hill, scale the city room. Place them both. Looks much better already, keep going". Read as: the city plot (the miniature and its ground) grows, mainly east; no room changes its cell. Next trial round runs; the exact shape is not approved yet. A bake version builds on feat/733-open-valley-1230 (laid ground, the ownership of a laid miniature cell).

## Go-ahead 2026-12-31

Asked, with the round 6 pictures and their sizes, "Are these sizes right, so I can start preparing this Fornost for a planned bake?", the user answered "Go on". Sizes as in storage/topics/fornost-balance-1230/round6 and NOTES.md. The bake version is prepared on feat/fornost-balance-1230, on top of feat/733-open-valley-1230.

## State 2026-12-31: handed over for the next planned bake

Branch feat/fornost-balance-1230 @ 3177f08878, contains feat/733-open-valley-1230 (FEAT.733): land this one for both. The landing gate passed. Never baked: the pictures are of a trial pasted into the shipped land.
Hand rows: the three gems of Fornost (gems_hand.json), GP.2 and LH.6 (land_hand.json), sides, growth and layout rows; each says how to undo it. One bake rule changed: a side whose kind a hand line states keeps it where a model stands on the line (side_takers.yard()). It also reaches 2162 east and 117328 south, which lose their field wall.
One fresh review of 22fbeba30d: LAND after one test fix (storage/topics/fornost-balance-1230/REVIEW-bake.md). After it: the test fix, ten more held points behind the north wall, a docstring. These were not reviewed again; the four covering test modules and the gate passed.
After the bake: test_fornost_small and test_laid_ground must run, not skip; the views of 3373 and 116642 again; look at 2162 east and 117328 south; rebuild the town model for its ground tint (`python3 -m tools.house_lab.fornost_small --world data/world`), then its import and stand-in hashes.

## Independent review 2026-12-31 · 22fbeba30d3b · fresh reviewer (subagent)

- reviewer: fresh reviewer (subagent)
- model: opus
- day: 2026-12-31
- sha: 22fbeba30d3b
- verdict: land
- check: test_laid_ground.py, test_side_takers.py, test_fornost_small.py
- source: storage/topics/fornost-balance-1230/REVIEW-bake.md
- recorded_by: e4b69b55-4dc7-5f60-b18e-8d2b4be949ba
