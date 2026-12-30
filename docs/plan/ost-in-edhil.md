# Ost-in-Edhil • architecture and delivery plan • 30 December 2026

## Current assignment

The user asked on 29 December to repeat the Moria Claude study, redesign, check, refresh and propose changes. On 30 December the user directed “Make a plan, thorough and strict. And assign parts to the Ost-in-Edhil worker on arch. Keep your exposer limited, be the architector.”

**Outcome** — From a broken copper gateway a player can read the raised citadel, descend through the hidden House and see two silver bridges spanning the same water. The player can still take every existing route, make the same discoveries and encounter the same hazards.

**Architect** — Codex Ost-in-Edhil, 01a2c13c. Own the order, constraints, cross-district checks and decisions. Review the worker's compact report at each decision point. No direct game edits or parallel implementation by the architect.

**A and B delivered** — Arch worker dc73de77 reported on the board in 7d6a7445288a. See storage/topics/edhil-1230/{baseline.md,cells.csv,section.md,checks.csv}. Build wide1230 retains all 391 targets. The original trial leaves a 4.6 drop and a bed intrusion. Test surface 4.0 beneath banks at 4.6 without moving the water rooms up a logical storey. The compact flight lacks landing space. Keep the two-cell flight as a candidate only.

**Decision, 30 December** — In the Arch executor chat the user was asked “Do you agree to that workshop move, on condition that the lid can be opened?” and answered “Yes, this looks like exactly the right solution” (board 001bef436017). Approve the 16 cells below and surfaces at 4.0 in 13386, 13381, 13382 and 13383, two steps below 4.6 banks, conditional on opening the rock safely. Use a normal future bake only. The forge flight and waterfall are separate decisions.

**B2 delivered** — The in-memory mesh study (storage/topics/edhil-1230/mesh.md) confirms the blocked decks and banks. Its prototype leaves slivers. The ordinary loose-edge test misses the grotto leak.

**C1 held after its one review** — FIX.2401, cave openings and dry roof protection, fd4d31f10420. The gate passed but the independent review found a gap south of 13361 and 15 intrusive faces in 13370 in the saved trial. Correct those, low ceilings under decks, the per-exit height test for shared banks and same-storey dry controls. See storage/topics/edhil-1230/c1-independent.md and board 2b5fbed5b0f4. The Arch executor owns corrections first, preserving any visibility work. Supply explicit answers to the hold, deterministic tests including bridge data loading, map-wide evidence and the bake cost handover. Keep FIX.2407 (old Moria gap) and FIX.2408 (floor strip) separate. Neither explains the south gap.

**Assigned now** — FIX.2412, underground visibility, goes before C2. Board 1c285c3a121d to the same Arch worker dc73de77. The runtime currently limits underground views to the occupied storey and excludes underground banks. A hole without visible water would fail the approved outcome. This is a source finding pending execution. Keep the runtime branch separate and reconcile it with the corrected C1 predicates before verification. Use the same relationships as the shell. Verify the player sees water from the deck and banks, and the deck and banks from water. Include negative controls for dry caves, unrelated rooms, hidden routes, lighting and fading. Compare map-wide changes before the move. No blanket visibility change.

**C2 held** — The same worker retains placement after both fixes clear review and the visibility checks pass. Record the approved coordinates and offsets separately. No Godot, bake, package changes or landing now. Reuse the gate at the reviewed tip. Coordinate shell steps 5, 6c and 7k and the hand and found changes with the next normal bake. D–H remain held.

## Evidence and authority

Use private knowledge commit 6494bae, readings/ost-in-edhil-2026-12-29, especially decisions.md, section.md, city.md, plan.csv, routes.csv and flight.csv. The December 28 bake measured 128 city and 23 House footprints, 391 directed targets and four additional neighbours. These counts describe the baseline only. The December 29 kit design changed 24 side assignments across seven rooms. FEAT.860 (surface ruins) landed, with visual verification outstanding. Use today's actual sources and build dates before drawing conclusions.

Both delayed Claude comparisons finished. The archive job closed successfully at $6.6236 total including the earlier truncated synthesis. Inspect keep/readings-runs/edhil-1229/compare-pilot/out/tower.txt and compare-remaining/out/*.txt. All 15 comparison groups including the geyser returned. Treat their proposals as hypotheses. Some saw only one side of a boundary. The 319 validated audit checks verify quotations and values only. Check disputed interpretations against both room descriptions, authored decisions and measured geometry.

Decision order is the user's recorded layouts, map travel and discovery rules, room text on both sides, actual built geometry, then model proposals. If new evidence conflicts with a recorded choice, quote both and escalate. Keep the 13304 → 13326 climb up and west, including the tower and three shop shafts fixed by MAPEDIT.537/538 (plaza alignment). Do not combine independent frame coordinates.

## A • Re-establish the reference before moving anything

1. Record current main SHA, map seed revision, last successful world package and hashes of the four study inputs. Check if a package is active. Never consume a partial build. If the current one is incomplete, use the last known complete one, label the difference and repeat only the affected measurements when complete.
2. Compare the union of both frames and tagged area against the old plan by stable identity. Include the four unnamed cliff targets, two blank water nodes and lethal geyser. List every addition, removal, change of frame, floor, footprint, kit, door and direction. Keep external approaches 12638, 12640, 12741 and 12742 in scope. Record actual targets from ways as well as edges. Reconcile 13375 down to 13376 and 13392 south to 12741 even when the edge lacks a destination.
3. For each moved cell record stable key, frame, east, north, logical level, floor offset, physical floor, width, depth, direct neighbours and changed contact faces before and after. Compare actual snapped footprints and arrival positions. Check all existing hand assignments, map edits, pending branches and owners before suggesting a write. No automatic remapping.
4. Save baseline.md and cells.csv. Every discrepancy needs a source, impact and disposition. Stop affected work on unexplained drift or another owner's active edit. Continue independent checks. B depends on reconciled identities and a consistent build.

### Candidate cells to remeasure

All coordinates are centres in space:ost-in-edhil. The original north translation is −5 cells. East and footprint stay fixed. Level +1 is a test of relative separation from water. It does not specify a physical bank height. The study's before and after are below.

| ID | Place | Before (E, N, level) | Trial (E, N, level) |
|---|---|---|---|
| 13359 | Artisan Works | 280, -197, 0 | 280, -202, 1 |
| 13360 | Candescence Hall | 281, -197, 0 | 281, -202, 1 |
| 13361 | Gilded Suspension Bridge | 282, -197, 0 | 282, -202, 1 |
| 13362 | Coruscate Hall | 283, -197, 0 | 283, -202, 1 |
| 13363 | Gemstone Works | 284, -197, 0 | 284, -202, 1 |
| 13364 | Coruscate Hall Steps | 283, -196, 0 | 283, -201, 1 |
| 13365 | Coruscate Hall | 283, -195, 0 | 283, -200, 1 |
| 13366 | Glass Works | 284, -195, 0 | 284, -200, 1 |
| 13367 | Gilded Suspension Bridge | 282, -195, 0 | 282, -200, 1 |
| 13368 | Candescence Hall | 281, -195, 0 | 281, -200, 1 |
| 13369 | Metal Works | 280, -195, 0 | 280, -200, 1 |
| 13370 | Candescence Hall Steps | 281, -196, 0 | 281, -201, 1 |
| 13371 | Stately Concourse | 281, -194, 0 | 281, -199, 1 |
| 13372 | Along a Resplendent Corridor | 281, -193, 0 | 281, -198, 1 |
| 13373 | Regal Repository | 280, -193, 0 | 280, -198, 1 |
| 13374 | Cylindrical Stairwell | 281, -192, 0 | 281, -197, 1 |

## B • Prove sections and try to disprove the candidate

Deliver section.md and checks.csv. Use one row per check with baseline, candidate, measured value and units, evidence path, pass, fail or unknown, and next action. Use the same tests for all alternatives. Identify what the current generator can already express. Never count an unknown physical dimension as a pass.

1. **Channel profile.** Draw a measured east–west section at north −201 through west 13370, water 13386, east 13364 and chamber 13387. Compare unchanged, flat translation, elevated workshops with fixed channel, and the late Claude proposal raising 13386/13381/13382/13383/13387 together. Account for downstream 13379, chamber door, slab thickness, about fifteen feet of water, bank lips, ceiling and overhead vault. The flat move previously overlapped three footprints. Reject accidental overlaps, reversed flows, exposed secrets or an impossible section. A storey change alone proves no clearance.
2. **Steps and deck.** Preserve four directed bank links. West has two dry treads, a chain and submerged continuation. East matches above water and stops just below it. Keep the two decks visible across one volume, with no side wall closing off the opposite bank. Check from 13360 and 13362, then 13368 and 13365 in both directions. The southern deck 13361 must span only the water half as open void. Seal the eastern half above 13385 with rock. Preserve the grotto's sole watery entrance from 13384. The northern deck 13367 crosses 13382. Show the longitudinal section, supports, shell thickness, actual clear headroom and where any default rope or wall is selected.
3. **Hidden route.** Test the submerged panel from both banks and the water. Keep HIDDEN, door states and discovery mechanics. Keep the west door from 13387 flush. Compare compact and extended 63-step runs through 13388. At 0.25 run, 15.75 of a 16-unit cell is used. Locate both landings explicitly. Trial a 4.6 drop over 63 risers with 13389 and 13390 together one storey lower. Preserve the guarded north turn, a clear lined daylight duct and separate Metal Works ventilation. Reject a sightline from 13369 into the forge. At the other end align the forty-step iron spiral at 13374 with 13357 using actual portal transforms, arrival direction and floor gap.
4. **Overlooks.** Check one visible fall east of 13309 and west of 13301 near (293, −197), roughly thirty feet below. Identify the existing visible source before proposing new scenery. Reject a duplicate fall, the full translation that puts 13351 inside the workshop vault, and the eight-room split that reverses 13379 south and 13380 north. Preserve water hazards and asymmetric returns. Keep this sightline study independent from channel movement.
5. **Whole map.** Recheck every directed route and flag in both frames, all six workshop boundary links, transverse overlap, occupied solids, exterior leaks, arrival-to-first-decision distances and clearance. Snap first. Preserve room IDs, reverse asymmetries, FLOW, NO_MATCH, UNMAPPED, secrets, lethal edges, GUARDED and named doors. Compare unrelated rooms for unintended change. Return a ranked recommendation with reasons and the smallest unresolved test. If none survives, keep the baseline.

## C–H • Implementation order

Each row becomes a bounded assignment only after the preceding evidence and the architect's recorded release. Reuse an existing ticket where its scope matches. Never take over another owner's work. Hold optional detail behind the playable route.

| Part | Prerequisite and scope | Observable acceptance |
|---|---|---|
| C · Workshop prototype | B and user choice of section. Start with the bank slice, both decks, the hidden panel and the chamber. Integrate the remaining workshop cells and spiral only after the slice fits. | One continuous vaulted space, dry tread count correct, no sight into grotto or forge. All entry and return routes intact. Compare with FIX.1509, finished masonry, separately. Its list of sixteen rooms is independent of the moved set. |
| D · Forge and House | C fixes landings. Set the Banister, pool and forge, then the 13350 widening descent, 13348 column rows, 13347 spray, ledges 13340/13345 and 13343 jet. | The west flight descends continuously. Check both arches and guarded turn. A player sees the jet hit the dome and a dry route around it. Four approaches to the lethal centre remain. No safe crossing or shaft shortcut. Test the spiral from both frames. |
| E · Citadel and street | Preserve the authored stair and shaft. Reconcile FEAT.860 faces in 13307, 13313, 13318, 13324, 13329, 13330 and 13352 with the latest build. Keep 13352 gallery light well clear of the stair, 13324 windowless, 13328 screened and 13330 half-walled. | Inspect from 13304, 13326 and 13322. Both north and east falls pass through open air to 13330 and 13326 respectively, with no safe stair cue or broken shop floor. Keep the two-storey drops. The late taller tower proposal is held unless a true section and user approval justify changing the stack. |
| F · Entrances and park | E fixes the silhouette. Copper gate 13320, forest breach 13264, rampart 13239, belfry 13277/13241, iron gate 116253 and park 13267/13274. | Distinct approaches, supported remnant walls, open breach under the dangerous rampart. Keep the north vine route passable and the four cliff pairs intact. Confirm terrain and hazard data before classifying unnamed targets. |
| G · Bluffs, harbour and outlet | B sightline and F ground edges. Coordinate FEAT.259, terrain gaps, and FEAT.260, continuous rivers. Check 13246/13303, estate paths, 13290 rise, causeway 13293 and 99151 chain. | Test the late warning about 99129 inside 13291 and the 13294 slope through 13295 against landed FIX.1097, crowded way endpoints. Reopen only on reproduced failure. See the same spray from both overlooks, a continuous shore from 12742 and no gap from below. |
| H · Kit and final walk | After geometry settles, verify materials, lighting, hooks, chairs, gates and the blind walls. Reconcile FIX.2313, weathering and half-wall courses. | No generic replacement across the district. Verify granite at 13341, the distinct head chair at 13356, controlled gallery light, paired blue lamps, no false openings or duplicate fixtures. Walk both surface and underground routes in both legal directions. |

## Strict delivery gates

* **Before any write** check the board, owner, branch, package, bake dependencies and current player impact. Name the smallest change and rollback. Compare the no-bake alternative. If a change would rerun a bake, tell the user first which visible outcome changes, steps, actual estimate and alternative. A complete bake with checks can cost 30–60 minutes or more. No stand-alone bake is requested.
* **Before any Godot run** refine the ticket, claim only its paths, run applicable cheap checks on Arch per branch and merge, and obtain the two required looks, second fresh at higher effort. A review names its proving test. No test hardcodes these room counts. No debug geometry or special-case travel rules. Bundle only indispensable views in one serial run after review. First visible changes go to the user for a look.
* **Before landing** verify the final snapped geometry, both room sides and whole-room views. Run one landing gate on the exact tip, handover check and board request to the coordinator. Keep generated found data with its designated writer. If a hand layer changes, the coordinator refreshes found against the landing map before resuming the same package. No fresh package to repair a failed one. Bookkeeping-only reds stay for the next bake unless the user approves postponement for this one.
* **After landing** record SHA, actual package, changed rooms, gate evidence and unresolved views. An unknown stays open. Do not mark the surface kit, masonry or any adjacent ticket verified by association. Roll back a failing proposal at its own boundary and recheck all affected interfaces before shipping.
