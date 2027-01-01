---
id: "FEAT.924"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "High Worker"
verification: {"scenario": "Walk the bend and place groups on the narrow floor without feet over the drop"}
topic_plan: "docs/plan/moria-junctions.md"
fast_check: "Focused boundary and corner checks"
deep_check: "Crowd, deck, fight and Shift integration checks in a Godot slot"
implementers: ["4b239d31-938c-5f4c-97ec-74f75b0fed03", "High Worker"]
stage: "in-progress"
branch: "feat/moria-play-boundary-1231"
worktree: "mume3d-moria-play-boundary"
assignment: {"session": "4b239d31-938c-5f4c-97ec-74f75b0fed03", "name": "High Worker", "machine": "archalpha", "worktree": "mume3d-moria-play-boundary", "branch": "feat/moria-play-boundary-1231", "started": "2026-12-31T00:23:25Z"}
---

# FEAT.924 — Keep people and movement on narrow floors, with a manual play zone where needed
## Goal and scope

User, 31 December 2026, Moria session: “This narrow catwalks - how do they work? Are the rooms about normal size or the play agea scales?” “We shall try” “**Narrowing the floor doesn’t automatically narrow where players can stand.**

We need to fix this. This has to happen sort of automatically or manually”

A narrow walk must also limit standing and movement. Reuse people.floor (src/runtime/rooms/people_floor.gd) and actual floor and deck geometry. Honour explicit play zones and scale. Give authors a way to narrow the area where automatic geometry cannot describe a hazard. No room ID special cases.

## Acceptance

- Feet, including crowds and fighters, stay on the walk. Test a 4 m strip, a bend with a side arm, a broken end and an offset junction. Preserve ordinary rooms and Durin’s Bridge.
- Shift cannot leave the supported floor. Check a normal crossing for a corner cut even when both stops are valid. Keep fall and secret exits unchanged.
- Compare 1, 10, 24 and 36 occupants at normal scale before crowd compression. Report effective area, minimum clearance, any overflow and scale. Never let a narrow floor alone shrink a figure.

## Validation

Check the existing crowd, deck, fight and movement contracts and a focused regression. Use synthetic shapes from the Moria study. Never publish private study data. Record any part needing a future bake before changing inputs.

## Progress

Proposed after the Mahal’s Wells catwalk study. Reconcile FIX.2448. No production edit or bake yet.

## Note 2027-01-01

1 Jan 2027: floor routes near open edges fixed on feat/moria-play-boundary-0101 @ f73daefbb7 (2 commits over 42687a86ae: floor_route.gd, open_floor_smoke.gd). Two reviews, the second LAND. One Godot run passed: compile, open_floor_walk, open_floor, crowd, room_steps, play_zone; with the 13 mm guard about 11 mm to spare. The landing gate is red; every failure names files of the shared bake it stands on, none of these two. Lands only with or after the shared bake. Open: facing (FIX.2505), straight fallback where no way is found (3 in 54 million), 4.5 to 5 mm error beyond 16,384 units.

## Note 2027-01-01

1 Jan 2027, independent review of all ten commits at f73daefbb7 (storage/moria-m2/boundary/review-ten.md): LAND the code, keep the ticket open. Open before closing: (1) bake/play_zones.py record() drops a hand-written 'open' mark silently, and no room carries the mark, so nothing changes in the game yet; (2) twelve wider checks last ran before merge 42687a86ae and must be green at the landing tip; (3) Shift tests a step's end, not its line, and can cut an inner corner by 0.05 to 0.16 units; (4) open_floor_smoke prints overflow but does not assert it. Correction of the earlier note: against the shared bake the branch is ten commits and 22 files, not two.
