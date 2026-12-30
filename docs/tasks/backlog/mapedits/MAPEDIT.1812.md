---
id: "MAPEDIT.1812"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit worker"
verification: {"visual": "Open archway in the hill from 87, the marble stair and walkway inside the mountain"}
topic_plan: "self"
fast_check: "test_side_small"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["House kit worker", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "mapedit/1812-halls-entrance-1230"
worktree: "mume3d-hk-hallsgate"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "House kit worker", "machine": "archalpha", "worktree": "mume3d-hk-hallsgate", "branch": "mapedit/1812-halls-entrance-1230", "started": "2026-12-30T11:23:31Z"}
---

# MAPEDIT.1812 — Blue Mountains halls: the marble stair 86 and the walkway 85 stand inside the mountain, an open archway in the hill leads in

## Request

Request (the user, 2026-12-30, shown that the texts put room 85 inside the mountain and asked whether to close it in as a high, lamplit cave mouth): "Oh, this needs to be done then. Keep it in the mountain, in the instance and add the stairs etc. Also, i guess remove the doorleaf outside, make the entrance have an opening, sort of like archway"
Rooms / stable keys: 85 An Inlaid Stone Walkway (mume:1817127), 86 Marble Staircase (mume:9349375), 87 End of the Worn Trail (mume:5213486); beside them 77 Entrance Hall (mume:4207078), 88, 758, 760, 260, 515
Expected result: 85 and 86 stand in the halls' place under the mountain: 85 closed in, high and lamplit, 86 a very large marble stair from 85 up to the surface with a paved road beside it. Outside, the hill west of 87 shows an open archway, lamplit, with the stair going down behind it, and no door leaf. The iron doors between 77 and 85 stay as the texts name them. Replaces the hand reading "sky open" of 2026-11-30 for 85.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- From 87 looking west: an open archway in the hill, no leaf, lamplight and the marble stair going down behind it.
- In 86: marble stair, carved walls with runes, torches, the smooth road beside the steps, rock overhead; no open sky.
- In 85: inlaid stone floor, closed high rock, the smooth wall west; no open sky, no slab over the gate.
- 87-86-85-77 walked both ways without a jump; 88, 758, 760, 260 and 515 keep their places and ways; no hole where 86 lay.

## Validation

Capture rooms: 85, 86, 87, 77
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

## Note 2026-12-30

The user, 2026-12-30, on the drawings and on dropping Blue_Mountains_Hold.glb at this entrance: "Yes, replace the gate completelly." and "yes, absolutely. But with a gorgeous gate inside!" So: the open archway in the hill, no leaf, Blue_Mountains_Hold goes from this entrance by the user's word; inside, the great iron doors between the walkway 85 and the Entrance Hall 77 become a showpiece.

## Note 2026-12-30

Slice 1 (rooms and heights) on mapedit/1812-halls-entrance-1230 @ ffaf3bcec1: 86 inside, falls 4.6 m, 85 closed, leafless arch at 87; inner gate 5.0 x 6.2 built and seen in the engine. Now: stair statement, treads, vault. No bake yet; drawing to the user first

## Note 2026-12-30

85's inlaid floor stays for the next round. Land with --changelog=TEXT, because an older commit trailer on the branch says more than a visitor sees; use: 'At the dwarves' door in the Blue Mountains an open stone archway replaces the iron door, and a great marble stair with a paved road beside it leads down into the mountain.'

## Decisions and evidence

30 Dec 19:43, House kit: branch mapedit/1812-halls-entrance-1230 @ 79a596a7e7. A name clash had kept the passage from being built at all; mended. Engine: hall_stair (2578 checks, closed all round), architecture, portal_icons, gate_head green at this SHA; 12 further smokes green at cadbab21ac except entrance_models (waits for bake1230e). Before landing: merge main after bake1230e, rebuild the small Fornost and Bree with their stand-ins, a baked world of the branch, the pictures of REVIEW-PASSAGE.md, the user's look.
