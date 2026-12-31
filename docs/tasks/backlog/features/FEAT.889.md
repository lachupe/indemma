---
id: "FEAT.889"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Moria"
verification: {"scenario": "The user sees hall, stairway and plaza from their stops with the normal game camera and accepts the size; steps are 60 wide"}
topic_plan: "self"
fast_check: "tests/great_way_gate_smoke.gd"
deep_check: "trial bake with the new places, walked in both directions"
implementers: ["8d4accec-9c08-5e32-94ed-04f5d44ea98e", "Moria"]
stage: "in-progress"
branch: "feat/moria-durins-gate-1229"
worktree: "mume3d-moria-gate-1229"
stage_note: "Look trial in progress."
assignment: {"session": "8d4accec-9c08-5e32-94ed-04f5d44ea98e", "name": "Moria", "machine": "archalpha", "worktree": "mume3d-moria-gate-1229", "branch": "feat/moria-durins-gate-1229", "started": "2026-12-29T02:53:14Z"}
---

# FEAT.889 — Moria | Durin's Gate at true size: hall, two-hundred-foot stairway and Ruined Plaza
## Goal and scope

Request: the user to Claude session Moria. 28 December 2026: "Moria may be spatious and big, as well as tiny and narrow. / Dont be afraid to
try things out. / Where I am careful a bit - set and test the dsign of the big global connections, landmark object, how they sit, how they feel."
29 December 2026, on the fork pictures: "I mean, it looks ok, but the places are not big, are they? Durins bridge chasm withcdarkness is good. /
Align with the house kit session, for reviews and planning".
Outcome: 34357, 34356 and 34355 get the size their words give (34356 "two hundred feet wide"). First a look trial, then the map.
Depends on: FEAT.879 (its look stage and generator).
Constraints: ADR 0585 (a window gives daylight by day), 0500 (exit directions first), 0567 (common stops), 0479 (bigger rooms, no scaled zone).

Fact and owner: none new for the look trial. Room places belong to the layout's hand placement.

## Acceptance

- From the stops of the hall, the stairway and the plaza the normal game camera shows floor that ends in darkness, no lit outline of a wall. The user accepts the size from pictures.
- The stairway is 60 units of steps wide between its cheeks and climbs the full 9.2 from hall to plaza with continuous footing.
- In the map: west doors to 14967, south ways to 34358 and 34354 and the way east up stay straight and walkable in both directions. No new arrow, overlap or change of MUME topology.

## Validation

Fast: tests/great_way_gate_smoke.gd. Pictures from the three stops for the user. Deeper: a trial bake with the new places before landing.

## Decisions and evidence

[Plan and both reviews](<storage>/durins-gate-1229/PLAN.md). Plan and routes reviewed by session 01a2bd47, stone and supports by 01a2ba4d,
29 December 2026. Placement is a proposal by session Moria until the user has seen the pictures.

## Handoff / resume

Updated: 2026-12-29 UTC
Commit: feat/moria-durins-gate-1229 from d1a9abf47a
Implemented: plan and offline overlap check (no overlap among 1,366 Moria rooms). Look trial in progress.
Validation: none in the game yet.
Next action: review the look trial, one picture run, show the user.
Blockers / unverified: arrows after the move, west portal, Cargo Road and Warehouse in both directions.

## Note 2026-12-29

Look trial round 2, 29 December 2026. Branch feat/moria-durins-gate-1229 @ ad1ef8408d; great_way_gate_smoke 15 checks ok; 11 pictures in <storage>/durins-gate-1229/shots/g2. Second review in <storage>/durins-gate-1229/review-2.md, its findings 1 to 6 fixed. The darkness is tuned per picture stop: the map needs a dark that follows the figure. Open before the map: capped cut on the broken statue, level wall courses beside the stair, the plaza's south opening to 34354, both directions at 34358/34359, 34354 and 14967. Waits for the user's look.

## Note 2026-12-29

Stone review by 01a2ba4d, 29 December 2026: no blocker in 2e771005b5; flight lengths, bearing at the landing, cheeks, rib stations, statue bases and the 8 m throat match the plan. Since then the stair stones went from 2.0 to 6.0 long (ad1ef8408d): show them that before the map.

## Note 2026-12-29

The user on look round 2, 29 December 2026: "I am not sure about the colors selected for the floor tiles, does not look very dwarven to me. Check with the design, check with the architecture concept." "The dwarven gates for sure had NOT window above them." "Also this square tile set used everywhere is NOT correct. Moria walls are hewn, polished and porcessed stone - align as well". The Codex Moria session is the architect and reviews idea and implementation. ADR 0589, 0590. Proposal for round 3: <storage>/durins-gate-1229/IDEA-3.md, waits for the architect.

## Note 2026-12-29

The user, 29 December 2026, with pictures of gabbro (speckled dark and pale crystals, streaked and mottled green, white and black within one stone): "Yeah, but THIS is what ment by this colours, not that each single tile has its own colors". So the plaza's colours lie inside the stone: every slab is the same speckled, streaked, polished rock. Replaces the per-slab palette of proposal B.

## Note 2026-12-29

The user, 29 December 2026: "Please, be CAREFUL. Develop and keep one style, better ask codex for the style guide". Building of round 3 is stopped until the architect session's Moria style guide stands; input in <storage>/durins-gate-1229/STYLE-INPUT.md. Then one small reference stage for the user's yes, then the gate.

## Note 2026-12-29

The user, 2026-12-29 13:20, on the reference corner (picture c1/together-eye.png, three stones together at eye height by torch): 'Looks good to me, let codex session decide and go on'. The Codex Moria session decides stones, floor form and pier sizes from round 2 and releases the Gate rebuild.

## Note 2026-12-29

Architect (Moria Crossroads), 29 Dec 15:15, on the reference corner: keep pier sizes 1.44 / 2 / 2.7 m and the 1.9x Gate trial if sightlines stay clear; large granite flags where dwarves laid a floor, continuous cut stone for hewn surfaces, gabbro bases, marble highlights on steps; keep the grain, quieten the strongest veins; check ceiling cutaway and palette shader before transferring. The Gate's stair and hall floor stay marble because rooms 34355 and 34357 name it.

## Note 2026-12-29

Prepared 29 Dec, nothing run: (1) neighbours: Cargo Road 34358 at (83.75, -209.25, 0) 3.5 x 2.5 touches the hall and keeps the way south straight, the reviewed place would bend it; tunnel bend 34354 at 7.1; <storage>/durins-gate-1229/neighbours/neighbours.md. (2) The game's plain surface kind holds the polish without a shader change when asked for 0.37 / 0.18 / 0.38; its highlight is weaker; <storage>/durins-gate-1229/shader-and-cutaway.md. (3) Commits d54cb5b7d9 and 58f688619b are untested. Next step: <storage>/durins-gate-1229/RESUME.md.

## Note 2026-12-29

Prepared while the architect is away: the hall can be built with four great piers beside the way, to compare with the empty hall from the High view and from the floor. Branch feat/moria-durins-gate-1229 @ a538311943, not tested yet; test and one picture run wait until the release is through. Decisions wanted: storage/durins-gate-1229/RESUME.md

## Note 2026-12-30

Architect, 30 Dec: Cargo Road 3.5 x 2.5 touching the hall, bend 34354 at 7.1, Warehouse separate, hall floor in large marble flags with quieter joints, four great piers 10 m off the axis with 16 m clear, Long Stair foot at -20.6 with the Sloping Passage raised. Paper study of the first junction below the plaza (34353), nothing run: with these heights the road climbs to the plaza at 20.5 degrees; raising the junction to 4.1 and the bend to 7.6 and widening the Warehouse 8 m east gives 13.9. Waits for the architect: <storage>/durins-gate-1229/junction/junction.md and gate-junction.png.

## Note 2026-12-30

Architect, 30 Dec 03:29: version C adopted (junction 34353 at 4.1, bend 34354 at 7.6, Warehouse 2.5 x 1); the plaza's south mouth gets two fluted load piers and a sunk band of dark paving, no signs or arrows. Paper plan carried east: today the Dark Road climbs to a shore 9.2 m above the lake though its words only go down; the proposal lets it fall 4.4 degrees to the water, closes a 16 m hole and straightens the swim north. 38 exits checked, all straight. <storage>/durins-gate-1229/gate-east/gate-east.md, geometry.json. Nothing run.

## Note 2026-12-30

Architect, 30 Dec 03:34: lake shore at -8.8, water stays -9.2; the plaza stays one continuous floor with flush courses of darker stone leading to the south mouth, no painted stripe. Paper plan of the north arm: mine junction 34367 at 2.0, footpath over the slab to 3.6, narrow walk sagging to -0.8; option to lower four Copper Road rooms so the walk has 7 m of dark under it instead of 2.8. 34 exits checked, nothing new bent or jumping. <storage>/durins-gate-1229/gate-north/gate-north.md, geometry.json. Nothing run.

## Note 2026-12-30

Mine stair on paper (storage/durins-gate-1229/gate-stair): an offset flight of 46 steps with four tight turns from the working face 34374 up to the walkways 37421, as both rooms' words say. Working face grows to 2 x 2 cells, no other room moves; the four upper rooms must be drawn as walkways round an open well. 18 exits: nothing new bent, jumping or overlapping, alone and on top of gate-east and gate-north. The game still counts it as a jump because it rises two storeys. Waits for the architect; nothing tested or in the map.

## Note 2026-12-30

Architect, 30 December 03:46: mine stair adopted as design candidate (offset flight, working face 2 x 2, upper walkways round an open well). The two-storey jump is an explicit engine hold: no global rule change, no build this round. For any future Gate trial the Warehouse arrival stands at east 87.0, 4 m east of its proposed centre, to pass from the junction stop. Existing drawings stay. Paper batch closed; Copper Road lowering still held for review. State: storage/durins-gate-1229/RESUME.md.

## Note 2026-12-30

Gate trial, 30 December: first and independent second review done (storage/durins-gate-1229/review-4.md), tip dca77893e5. Architect 08:59: 'south mouth' means the plaza's mouth toward the bend, still a wall; the one picture batch shows the hall's south passage in High and eye, and the plaza looking south in High labelled as the BEFORE view. No new mouth is added to the trial. The picture run waits for the release owner's word, 0.6.0 is still a draft.

## Note 2026-12-30

Gate trial @ dca77893e5: great_way_gate_smoke passed (15 checks), one picture batch of 20 done. storage/durins-gate-1229/pictures-4.md and shots/g4/. Four piers and marble flags read well both ways. Faults: open groove bottoms on the shafts, brass-like shine on the piers, a glowing back wall in the hall's south passage, far joints dashed at eye level, 65,712 triangles against 60,000. plaza-south is the before view, the plaza mouth is still a wall. With the architect.

## Note 2026-12-30

Order of 10:55 built on feat/moria-durins-gate-1229 @ 414dc5ed69: plaza south mouth with paired load piers and flush dark courses, grooves closed, softer polish, passages end black, rubble off the opening and picture stands. Not parsed or run by the engine (no run ordered). Open: far joints, lit outlines in High, about 67,700 triangles estimated against 60,000, lintel may hide plaza floor from the south High view.

## Note 2026-12-30

Lintel over the plaza's south mouth checked on paper both ways: as built it hid the figure for 5 m of the walk looking north, a closer one still 2.75 m, so it is cut when camera or figure is beyond the wall line. Picture-only light removed. Branch feat/moria-durins-gate-1229 @ b3bee13d74, not run by the engine; test and captures on hold by the architect (Crossroads first).

## Note 2026-12-30

The user, 30 December, on the Gate and Crossroads pictures: "You have brand new halls, yellowish (is this correct?) and lights in the walls, working and functional. But moria is abandoned orc inhabited place. Who does the lights? Who fixes the things? It should be dirty, dark, covered with dust and may be a little cobwebs. (very little, dust is better) I mean figuratively, not extactly do this". Then: "What you do right now is the brand new look, and it looks great." Section 'Age over the good work' in docs/plan/moria-design.md.

## Note 2026-12-30

Age layer for the Gate trial written: dust with worn lanes along open ways, stained walls, dark broken lamps, chips near the walked lane. Branch feat/moria-durins-gate-1229 @ 79fc4b6fde; paper check for a lone arrival and a party of 12 done, shaders pass a GLSL check, not run by the engine. Only the player's own light shines on stone in the game, companions add none.

## Note 2026-12-30

The Gate trial's darkness is measured from whoever carries the light, same reach and lamp (architect, 12:52). Branch feat/moria-durins-gate-1229 @ c41f17c095, not run by the engine.

## Note 2026-12-30

The user, 30 December: "Well, make the lantern light stronger or so, so that you see enough of it", then "Propose different strength" and "This us about game play after all!". Three strengths put to the user on paper (floor light x1.7, x2.4, x4 against today; energy/falloff 2.6/0.10, 3.4/0.0, 4.6/-0.15, today 1.8/0.31). Earlier requests: FIX.1379 (28 November, 1 December, 24 December). The choice is the user's; no code changed yet.

## Note 2026-12-30

The kit session approved the dust for the trial (message a1c943f80106): dust 0.15/0.155/0.165, roughness 0.95, shine 0.10, residual lane polish; granite grain and marble veins stay on worn treads; no shared material change. The branch already holds these values. To check in the picture run, at eye height: the lane at the plaza south threshold (mouth-low, mouth-return) and the stair nosings (stair-low).

## Note 2026-12-30

The architect, 30 December (c43b9a72acd8): the wall split for Moria is adopted: great halls get fitted full-span walls, Durin's Gate first, then the First Hall and Broad Stair (34064, 34065); dug rooms, tunnels and mines a continuous dressed cut-rock shell, natural rock rough, laid masonry where named; every opening and existing wall stays until its replacement works. The Gate trial's test and one batch of pictures may run after both reviews and after bake1230e has landed.

## Note 2026-12-30

The architect, 30 December (36bfb7ceab14), on Moria's long roads: one continuous great-hall treatment along each built road (Hwain's, Durin's, Azaghal's, Mahal's and the others); cornice, base, openings and pier rhythm continuous at room seams. Break only at an evidenced threshold: chasm, exposed span, natural cave, collapse, gate or deliberate transition. No enclosing a bridge, shaft or open drop. Actual widths, entrances and direction changes stay; no generic panels.

## Note 2026-12-30

Durin's Gate trial, 30 December: first of two reviews said hold (a test limit the rubble breaks, stone tints not turned to linear light, joints and loose things without the right dust). All mended on feat/moria-durins-gate-1229 @ 0c417e0a62, with the brighter lantern and main merged. Second review started. No engine run yet: the test and the one picture batch wait for that review and for package bake1230e to land.

## Note 2026-12-30

The architect, 30 December (25eb0651ab33): First Hall and Broad Stair approved for trial. 24 m clear, pier rows at 7 m, crown around 34 m; pairs at room middles and seams, omitted or shifted at the north opening, stair landing and shaft-lit threshold; none in the tread run; 14 m clear walk across the stair mouth, edges flaring into the hall; the upper floor cut back over the flight, headroom checked both ways; daylight rakes across the shafts, dust at their feet. The 20 wall readings are agreed. Each capture run is agreed with the architect first. Plan: storage/moria-walls-1230/first-hall-plan.md.

## Note 2026-12-30

The architect, 30 December (2f97073c9304): First Hall pier pairs at 20, 28, 36 and 44 m from the Broad Stair's stop, an even 8 m; 5.5 m clear at the stair head; check that the return view down the stair frames the axis between the first pair.

## Note 2026-12-30

Durin's Gate trial, second review 30 December (review-6.md): hold for one line, the paints were read before they were set; mended as the reviewer asked on feat/moria-durins-gate-1229 @ 936712b534, no third review needed. Next: great_way_gate_smoke once, then one batch of 20 pictures, both after bake1230e has landed and agreed with the architect.

## Note 2026-12-30

First Hall and Broad Stair trial drafted on feat/moria-first-hall-1230 @ 65f05c4409 to the architect's measures, by lantern and by day; not run and not reviewed yet. It waits behind the Durin's Gate run, which waits for bake1230e (still in its gate after the bake, waiting for a slot at 21:20).

## Note 2026-12-30

Durin's Gate trial, first engine run 30 December @ 936712b534: great_way_gate_smoke passed (27 checks), 20 pictures in storage/durins-gate-1229/run-1230 with look.md. Nothing burnt under the 3.4 lantern. To mend: floor too clean, wall feet black, loose stones' dark sides, load pier heads before the normal camera. Sent to the architect for judgement.

## Note 2026-12-30

The architect, 30 December (523ef59e6987): the Gate passes for massing and legible approach, still a lighting and material trial. All four fixes adopted, the dust also in the First Hall: traffic polish a narrow broken path, heavier dust pockets at pier feet and recesses, darkness beyond the lantern kept. Check reverse views for the high doors' silhouettes and clipped pier tops. First Hall slot free; report completion.

## Note 2026-12-30

Second review of both halls, 30 December (storage/moria-walls-1230/review-first-2.md): ready for the engine run, nothing blocking. Its two small findings (a pier without a stump, no check of the swap) mended after it. Running both smokes, then one picture run for both halls.

## Note 2026-12-30

Both hall smokes pass in the engine @ fa5dbef53e (First Hall 33 checks, 35,664 triangles; Gate 35 checks, 69,731 with the cut piers counted). One picture run for both is queued; after it Moria captures pause until the architect releases the slot (89711f2f0257).

## Note 2026-12-30

30 Dec: both Moria trial halls pass their tests at feat/moria-first-hall-1230 @ 9e75b3a049 after review 3; new pictures wait for the architect's release of the capture slot. Gate has 69,128 triangles, aim 60,000.

## Note 2026-12-31

The user, 2026-12-31, after the second pictures of Durin's Gate and the First Hall (9e75b3a049): 'Now this gives a good vibe!' A first look at the mood, not yet a closing acceptance.

## Note 2026-12-31

31 Dec: final trial pictures (30 of 30) @ 15bbc48d42, judged in storage/moria-walls-1230/run-1231/look.md. Daylight, wall stains, brackets, passage frame met; stair fronts from below, black sides of near stones not met; new hard edge on First Hall piers. Sent to the architect. Not closing acceptance.

## Note 2026-12-31

31 Dec: trial tip 827e71159e. Stair fronts, near stones, pier edge mended (not yet seen in pictures). Gate 69,434 -> 62,206 triangles, at most 59,422 shown at once (cut stumps and full south piers alternate), aim 60,000. Both hall checks pass.

## Note 2026-12-31

31 Dec, architect 3ccc33fa9aa9: neighbours begin at the hall wall at all openings; the Bend in the Underground Road's own road descends 1.6 m from the Ruined Plaza over 5.7 m, eased; hall owns door frames, the game leaf and state; closed eastern doors look broken but block, and stay secret from the east side. Trial mends are checked in the integration pictures. Waits for the M2 production placement, no date yet. Plan: storage/moria-walls-1230/integration-plan.md.

## Note 2026-12-31

31 Dec: the approved stone pictures (gabbro, granite, marble, plaza) saved with script and checksums in keep/moria/2026-12-31/hall-stones-f897a55f876e; the only copy was on the rented machine, given up today.

## Note 2026-12-31

31 Dec: the approved stone pictures (gabbro, granite, marble, plaza) saved with script and checksums in keep/moria/2026-12-31/hall-stones-f897a55f876e; the only copy was on the rented machine, given up today.

## Note 2026-12-31

31 Dec: took over the open work of FEAT.451, FEAT.671, FEAT.755, FIX.1407 and FIX.1937, closed as superseded. Listed in docs/plan/moria-design.md, section 'Taken over from closed Moria tickets, 31 December', with branches and first steps. This ticket must not close as if that work were done.

## Note 2026-12-31

Dug-room wall classification and cut-rock proposal written (paper only): storage/moria-dug-1231/proposal.md. 1,365 rooms: 877 dressed, 192 natural, 151 rough, 119 open works, 23 masonry, 3 special; 211 weak. Waits for the architect's answer on three questions.

## Note 2026-12-31

Architect accepted the finished cave shell as base for dressed rock, side-by-side look before rollout (bb357d450bb1). Second pass, paper only: storage/moria-dug-1231/secrets.md, halls.md (33 fitted, 5 cavern halls), marks.md. A secret side never shows a change of finish.

## Note 2026-12-31

Inner sides of the great halls checked against words and M2 levels: storage/moria-dug-1231/shared-sides.md. 67 of 69 clean; wall between 34062 and 34061 stays; Lowly-Lit Hall 9.2 m step, Blackened Hall headroom, Salon and Trolls' hall sizes are with the architect. Paper only.

## Note 2026-12-31

Four hall placement exceptions filed for the next district pass: storage/moria-dug-1231/placement.md (Lowly-Lit Hall step, Blackened Hall headroom, Salon length, Trolls' hall size). Geometry unchanged, paper only.

## Note 2026-12-31

Session Moria (8d4accec) hands over: <storage>/durins-gate-1229/HANDOVER-2026-12-31.md. Working branch is feat/moria-first-hall-1230 @ 827e71159e, pushed; both halls wait for the M2 production placement.
