---
id: "FIX.1232"
kind: "fix"
status: "parked"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"visual": "Front stair at 14417 clears 14416 footing margin cleanly"}
topic_plan: "self"
fast_check: "Focused front-stair footing clearance test"
deep_check: "quick_gate --landing + bake"
landed: "70f356abf1c3 2026-12-19"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification", "agy-ca702afd"]
stage: "in-progress"
branch: "fix/1232-square-floor-1224"
worktree: "mume3d-refix-f"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-f", "branch": "fix/1232-square-floor-1224", "started": "2026-12-24T18:00:30Z"}
track: "House kit track"
---

# FIX.1232 — Room 14417: its front stair at a frame front stands within the footing margin of 14416's core
## Goal and scope

Request: split from FIX.977 (review 2026-12-17): room 14417 (city, a frame front) is the one room of FIX.977's 16 its rule cannot hold.
Outcome: 14417's front stair at its frame front stands on its room's plate, or the reason it cannot is decided. Today its stair stands
within the footing margin of the neighbouring room 14416's core, so the core cannot reach the stair (ADR 0424: never onto another room's
core) and the census names it "reaches another core". A layout / neighbour-core matter, not FIX.977's rule.
Depends on: FIX.977
Constraints: ADR 0287 (the stair at a face keeps its spot), ADR 0424 (the core reaches the stair, never onto another core); the game's
footing check (PlateRim.opening_on(), WayRules.fit_on_plate()) asks the margin on every side.

Fact and owner: plate.front_stair, owner bake/planes/planes_region.py:core_holding_stairs.

## Acceptance

- 14417's front stair is held: it is not in the planes report's `front_stairs_unheld` of a bake.
- 14416's plate still holds its own stairs; no stair at a face moves unless the user decides otherwise.

Capture rooms: 14417, 14416

## Validation

The census (bake/tools/stair_bounds_census.py) and `front_stairs_unheld` on a bake; pictures of 14417 and 14416 on the stair's side.

## Decisions and evidence

From FIX.977 (fix/977-face-rooms-1217): on the 2026-12-17 world the stair lies 0.2 past 14417's block plus the margin, and its reach
meets 14416's core. Choices for whoever takes it: the neighbour's core yields where the stair stands, the frame front's `at` is taken
elsewhere (the stair moves: needs the user), or the two rooms' layout gives the stair room.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: nothing
Validation: none
Next action: read why the layout puts 14417's frame front within the margin of 14416's core
Blockers / unverified: no bake read for these two rooms

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: 70f356abf1; check: tests/test_way_placement.py test_front_side_ignores_the_rooms_own_realised_space (read only) why: acceptance "14417's front stair is held: not in front_stairs_unheld of a bake"; data/world/planes_faces.json (dated 2026-12-22 20:24, after the fix) still has '14417' in front_stairs_unheld. not checked: why it is still unheld; no picture.

## Traced 2026-12-23 (Stabilize): not finished, back to open

The fix 70f356abf1 is in the data and moved the stair, but 14417 is still unheld for another reason: planes inside_block() allows a spot out to the block's half width 8 while the plate is a disc of radius 7, so the stair's corner lies 10.6 out, and the core cannot grow past the block and 14416. 302 of the 307 unheld rooms have a stair reaching past radius 7. Clamping stairs to the plate's rim would hold them but moves hundreds of stairs, which this ticket leaves to the user. First look at pictures of 14417 and a few others: whether the overhang shows at all is not known. Nothing built.

## The user's decision 2026-12-24: the room floor is square and the whole room

The user, 2026-12-24, on this ticket's pictures: "I think the upper wcreenshot was ok. May be the rule is too strict? May be the allowed area shouldn't be round but sqaure to start with?" Proposed back: make the floor square and full room size for every room, not only for rooms with stairs, recorded here and built later in a fixing session. The user: "Yes, do so." Decided: every room's floor plate is a square reaching the whole room square, one rule, no special case for stairs. No stair moves. Measured 2026-12-24 on data/world (geometry only, not the neighbour-core rule, no bake): the plate is a circle of radius 7 today (planes_faces.box_radii(7, 7): eight radii eased linearly stay inside a box only as a circle). Of the 307 front_stairs_unheld, all reaching that shape with margin 0.5: circle 7 holds 5, square half 7 holds 14, square half 8 holds 306 (14417 reaches 7.5). To build: the rim's shape and reach (bake/planes/planes_faces.py box_radii, bake/surface/surface_plates.py eased_rim and rim_of), what neighbouring plates do where they now meet, then a bake and pictures, slopes first.

## Note 2026-12-24

2026-12-24, branch fix/1232-square-floor-1224 @ fa8b1e5f5c, pushed, NOT to be landed yet. Changed: every dry room's plate is a square over the whole room (surface_plates.square_rim; surface plate_sd and published rim); removed eased_rim, box_radii, core_rim, the core growth for stairs and openings, way_down_reach, core_claims.Mates, stair_bounds_census, test_plate_holds_opening; facts rows plate.way_down_room and plate.front_stair replaced by plate.shape. Unrun: all tests, gate, ruff, facts check, import, bake, pictures (Arch closed for runs). Open: neighbouring squares now touch with no gap, so floor differences (walked exits too) may become one-point steps; face bands, cuts, slopes, canyon narrowing, river corridors and borders read this shape. Cores no longer move to stairs; flat land under a stair relies on the raster, unverified. Mountain rooms under drops no longer get a small blob. ADR for the decision (changes ADR 0497 part) still owed. Picture must show: 14417's front stair inside its floor with margin, 14416's own stairs on its plate, and neighbours where squares meet, slopes first.

## Note 2026-12-24

The user to the verification session, 2026-12-24, asked again about square floors (quoted their 'May be the allowed area shouldn't be round but sqaure' and the proposal of full square floors in every room): "Ahh, the lava and twisted floors. Yes, if we know this specific floor is a flat, man made (dwarf, elf ...) terrain, it should be generally \"civilized\". And if it does not stack with the other rooms, it is a general issue of the layout, design, stairs etc. And this, as ll moria tickets, also belongs to house kit session. Mostly moria, might be important elsewhere as well". So the ticket is House kit's. fix/1232-square-floor-1224 @ fa8b1e5f5c squares every dry floor, wider than this answer (flat, man-made floors); not to be landed as it is.

## Parked 2026-12-24

Parked on the user's word (Moria waits behind cities, Blue Mountains, outdoor places). Known: branch fix/1232-square-floor-1224 @ fa8b1e5f5c reshapes only open-land rooms (0 of 20,902 reachable rooms are in Moria): DO NOT LAND as it is. Build the plan's section 4 rule instead: Moria floors read as hall, works_in_cavern or cut are one flat plane, no dirt track; two such floors at different heights get a stair (words name stairs), a ramp (slope words; stair if drop over 2.5), or the layout is mended; a lava pool is a sheer edge, no stair. Moria's part is stage 3a (extends FIX.1589), after stage 2; the land's part (14417 with 14416) is stage 3c, free of Moria. Counts: 1,032 Moria rooms have such a floor, 878 ways between them, 203 rooms concerned. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).
