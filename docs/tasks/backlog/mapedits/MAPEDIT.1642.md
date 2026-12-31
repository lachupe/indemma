---
id: "MAPEDIT.1642"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
verification: {"visual": "Compare the wall faces below the battlements with the walk above and check each crowded room from its entrances"}
topic_plan: "self"
fast_check: "test_specs_apply.py and test_hand_exits_meet.py"
deep_check: "Verify wall alignment in plan and full-room views, walk gates and stairs after bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "in-progress"
branch: "mapedit/1642-last-bridge-1229"
worktree: "mume3d-last-mapedits-1229"
stage_note: "review of the layout on the world of tonight's bake, then a before/after table for the user before anything moves"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/1642-last-bridge-1229", "started": "2026-12-29T21:36:42Z"}
---

# MAPEDIT.1642 — Last Bridge Fortress — realign walls with battlements and give crowded rooms space

## Request

Request: “Add last bridge fortress for another re-layout review, i think. The walls do not quite match the battlement above. Some rooms are way too crowded. we need to fix this later”
Rooms / stable keys: space:the-last-bridge-fortress, whole fortress including Southern through Western Battlements (5633–5635), Above the Gatehouse (5636), gatehouse roof and armoury (5637–5638).
Expected result: The battlements sit convincingly on the walls below and players can move through furnished rooms without squeezing past props.

## Acceptance

- Overlay both levels in plan. Check the curtain walls and gatehouse supports against the walk above. Preserve intentional projections, openings and stair access.
- Identify crowded rooms by walking from each entrance. Check door swings, furnishings and space around stairs before changing footprints. Record a before and after placement table for affected cells.
- Verify approaches, connected exits and roof cutaways after the changes.

## Validation

Capture rooms: 5633, 5634, 5635, 5636, 5637, 5638

Include a view along the wall showing both levels together. Add full views of each crowded interior identified during review.

## Decisions and evidence

Deferred by request. No specific crowded interiors were named. Track the room 5615 down exit separately under MAPEDIT.1607.

## Note 2026-12-29

Taken over after the user pointed out that it was the one map edit still open. The order was a review for a new layout, to be fixed later. Start after the bake wide1229b, which changes the gate wall at 5630 (MAPEDIT.1609), the stairs of 5615 and 5619 (1607, 1608). First a plan of both levels laid over each other and a list of the crowded rooms; the placement table goes to the user before anything moves. No branch or worktree exists yet.

## Note 2026-12-30

Reviewed on main 39ef2040aa, plan and pictures. Nothing moved. 1. The tower's upper floors 5631 and 5632 stand over no room: they were placed over the Ruined Tower 5588 when it was 2 x 2 cells; it was later made one cell and kept the south-east quarter. 2. The tower's second floor 5630 and the battlements 5633, 5634 cross the south half of the courtyard, one row north of the tower's ground floor. 3. Gatehouse and western battlements stand over their rooms. Crowded: 5704 (about 17 lumps of rubble on a small floor), 5638 (stair and hatch on half a cell), 5635 and 5631 (rubble). Also wrong: grass floors on 5633 and on the gatehouse roof 5637. Proposal A, before and after (middle, size): 5588 (320,-70) 1x1 to (319.5,-69) 2x1; 5587 (321,-70) 1x1 to (321,-69) 1x1; 5581 (320,-68.5) 1x2 to (320,-68) 1x1; 5584 (321,-68.5) 1x2 to (321,-68) 1x1. All three levels then share the south and west wall. Proposal B: no room moves, masonry under the overhang only. Waits for the user's choice.

## Note 2026-12-30

The user decided, 2026-12-30, asked to choose between A (put the whole tower in one line) and B (move no rooms, add stonework): "I'd prefer a relayout, but with aligned plan." So the rooms move, proposal A, and every level is checked to stand on the one below, the cellars under the towers included.

## Note 2026-12-30

Build table (middle, size). 5588 (320,-70) 1x1 to (319.5,-69) 2x1; 5587 (321,-70) to (321,-69); 5581 and 5584 1x2 to 1x1 in row -68; armoury 5638 and roof 5637 0.5x1 to 0.5x2 at (319.25,-67.5), over the guard room too; cellar 5599 to (320,-69) under 5588; 5598 to (321.5,-69) 2x1, reaching under 5586; 5591 to 5595, 5596, 5597, 5600 and 123172 to 123187 three cells north with them. Gatehouse, battlements, temple and crypt stay. Looks: no grass on 5633 and 5637, less rubble in 5635, 5631 and 5704.

## Note 2026-12-30

Built at 374ba16977 (30 rooms), gate passed, but the review held it: the stair from 5587 would end under 5630's floor and 5630's south door would open on air. Amended by me, within the user's aligned plan: 5588 1.5x1 at (319.25,-69), 5587 1.5x0.5 at (320.75,-69.25) two storeys high with the engine's own stair, 5630 1.5x0.5 at (320.75,-68.75), 5631 1.5x1 at (319.25,-69) over 5588. All outer walls stay flush.

## Note 2026-12-30

The amended tower fits and the engine makes the stair, but the stairwell's outer walls stop at the first storey and the stair may be too steep in half a cell. A worker closes both (hand pieces first, a small rule only if needed). Not in the next bake unless it is ready.

## Note 2026-12-30

Second review at 9455173eb6: FIX FIRST. Open: the ground under the second floor (north of the stairwell) has no wall to the courts; 1.8 m headroom at the stair's head under a 2.7 m doorway; the courts' south shows a fence instead of the tower's stone; the facts page. All four with the worker.

## Note 2026-12-30

Handed over for the next bake: d66f40ff92, gate passed, review LAND. Pictures after the bake: the stair 5587 to 5630 and its head, the door 5581 south from the court and from 5588 (unfound, found), the courts' south and west edges, 5633, 5637, 5635, 5631, 5704, the whole tower from south and east.

## Note 2026-12-30

The user, 2026-12-30: "Land everything, orga decides when it goes in, i will take a look later". The coordinator sets the time; the ticket stays open for the user's look.

## Picture check 2026-12-31

Pictures of main 2081f0838b, 2026-12-31 (<storage>/rented/results/main-1231-095617-814095/pics/) m1642s, m1642e, m1642i, m1642d: the tower is closed to the ground, stair and found door drawn. Waits for the user's own look.
