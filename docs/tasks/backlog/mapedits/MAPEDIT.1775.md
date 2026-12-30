---
id: "MAPEDIT.1775"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
requests: ["MAPEDIT.1019"]
verification: {"visual": "The figure in 9606 stands on the rock's top, the cave mouth is in the rock, walks go round it"}
topic_plan: "self"
fast_check: "arrival_spots_smoke"
deep_check: "pictures after a bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "in-progress"
branch: "mapedit/next-1230"
worktree: "mume3d-last-mapedits-1229"
stage_note: "after FIX.2333 and FIX.2366"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/next-1230", "started": "2026-12-30T00:14:11Z"}
---

# MAPEDIT.1775 — The Carrock, step 2: the flat top with its climb, the cave mouth in the rock, and two walks round it

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- The figure in 9606 stands on the top of the rock, and the climb to it is seen.
- The way into 22617 is a cave mouth in the rock.
- Walking 8930 to 8931 and 8914 to 8930 never passes through the rock.

## Validation

Capture rooms: <room numbers for manual entries>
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

The rock itself (step 1, MAPEDIT.1019) is in the world of wide1229b; pictures of main show it at the river's edge. Left from that ticket: 9606 stands on the flat top with a climb up, the mouth of 22617 opens in the rock's own cave, and the walks 8930 to 8931 and 8914 to 8930 go round the rock instead of through it (8930 to 8931 crossed it by 11.9 of 16.9 units). Capture rooms: 9601, 9606, 8930, 8931.

## Validation

Capture rooms: 9601, 9606, 8930, 8931

## Note 2026-12-30

Planned, nothing built. The walks round the rock are FIX.2409 (client only) and standing on the top with its climb is FIX.2410. The cave mouth of 22617 stays the arch at the west edge of 9601, about 2 m from the rock: the rock's own cave lies south-south-west of 9601, and a west way must not read as south; a hand position for a cave mouth on the rock's flank would be new bake code. Plan: <storage>/mapedits-1229/plan-1775.md.

## Note 2026-12-30

The walk round the rock (FIX.2409) is handed over for landing, no bake. Next: FIX.2410, standing on the top; branch fix/2410-atop-the-carrock-1230.

## Note 2026-12-30

The top with its climb (FIX.2410) and the walk round the rock (FIX.2409) are handed over, no bake. Left on this ticket: the cave mouth of 22617 in the rock (new bake code) and the old plate of 9606.
