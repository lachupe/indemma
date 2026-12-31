---
id: "MAPEDIT.1805"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"
verification: {"visual": "121459 seen from 121458 is a 9.9 m dead hollow trunk facing south with no root over the walk or stumps and the door working in both states; south of the study 113336 stands a plain timber door at its floor and no tree"}
worker_size: "small"
topic_plan: "self"
fast_check: "focused Python tests of the hand layer and edges"
deep_check: "coordinator bake, then stills of 121458 and 113336"
implementers: ["bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "mapedit/1805-trees-1230"
worktree: "mume3d-hk-leaf"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "machine": "archalpha", "worktree": "mume3d-hk-leaf", "branch": "mapedit/1805-trees-1230", "started": "2026-12-30T03:49:55Z"}
---

# MAPEDIT.1805 — Two trees wear the wrong model: the treehouse 113334 is a dead stump, the rotten tree 121459 a healthy trunk

## Request

Request: 121458 "north needs a huge tree icon"; 121459 "actually a hollow trunk icon", "make it ONE instance, this room and room 1n".
Rooms / stable keys: 121458 Stand of Trees, 121459 Inside a Tree, 121460 Hole in a Tree; 113336 Irikan's Cleric Study, 113334 A Breezy Treehouse
Expected result: a dead hollow trunk at 121459; a plain timber door south of the study 113336

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- 121459 seen from 121458 is one 9.9 m dead hollow trunk facing south, no root over the walk, the stumps or the road, and its door works open and shut
- South of 113336 stands a plain timber door at the study floor and no tree model; the way south, its door states and 113334 are unchanged

## Validation

Capture rooms: 121458 121459 113336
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

Found by reading the room texts for FIX.2246 (storage/topics/seated-leaf-1230/PLACES.md, sections 1, 2, 7; textures/sheet-trees.png). 113334 A Breezy Treehouse: small wooden home twenty feet up a large beech, round terrace. Drawn: Single_Tree_Hollow_Old, a dead split trunk with a ground door. Proposed: props/meshy-houses/Treehouse (exists; door at 4.79 m), already planned for 113327/113329/113334/113335 in tools/place_by_hand/house_next_models.json. 121459 Inside a Tree: rotten hollow trunk, termites. Drawn: Tree_Trunk_Giant_Chamber, a living mossy trunk; the hand row (MAPEDIT.890/891, the user: 'north needs a huge tree icon', 'actually a hollow trunk icon') says itself that a dead trunk was wanted and lacking. Proposed: Single_Tree_Hollow_Old enlarged to stay huge. Needs a bake. The doors of FIX.2246 follow from the chosen trunks. No decision yet: architect's review first.

## Note 2026-12-30

Architect's verdict (board 56542a52e804): 121459 the dead hollow trunk at 9.9 m facing south; check roots against route and stumps and both door states in 3.47 x 3.88 m. 113336: plain timber door at the study's floor, no tree indoors; keep the way south, rooms and contents. The inside of 113334 (one wall, open terrace) is separate later work. Plan: storage/topics/tree-shells-1230/PLAN.md. Needs a bake.

## Note 2026-12-30

Review 2026-12-30: land. Corrected after it: the trunk is 8.8 m tall and ends at its cell's north edge (22d5b6cc2f), it stood 0.9 m inside the thistle patch 121461. In house-kit/next-bake-1230. To look at: stumps at 121458 may stand in the root flare; 113336, an indoor study by its text, is baked as an open-sky hill room, so its door is a leaf between posts: separate later work with the treehouse's inside.

## Picture check 2026-12-31

Pictures of main 2081f0838b, 2026-12-31 (<storage>/rented/results/main-1231-095617-814095/pics/) m1805, m1805d: the hollow trunk stands; the study 113336 has a field gate in a stone wall under open sky, not a plain timber door of an indoor study. Trunk right, door open.
