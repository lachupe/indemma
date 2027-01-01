# Ost-in-Edhil • architecture and delivery plan • 30 December 2026

## Current assignment

The user asked on 29 December to repeat the Moria Claude study, redesign, check, refresh and propose changes. On 30 December the user directed “Make a plan, thorough and strict. And assign parts to the Ost-in-Edhil worker on arch. Keep your exposer limited, be the architector.”

**Outcome** — From a broken copper gateway a player can read the raised citadel, descend through the hidden House and see two silver bridges spanning the same water. The player can still take every existing route, make the same discoveries and encounter the same hazards.

**Architect** — Codex Ost-in-Edhil, 01a2c13c. Own the order, constraints, cross-district checks and decisions. Review the worker's compact report at each decision point. No direct game edits or parallel implementation by the architect.

**A and B delivered** — Arch worker dc73de77 reported on the board in 7d6a7445288a. See storage/topics/edhil-1230/{baseline.md,cells.csv,section.md,checks.csv}. Build wide1230 retains all 391 targets. The original trial leaves a 4.6 drop and a bed intrusion. Test surface 4.0 beneath banks at 4.6 without moving the water rooms up a logical storey. The compact flight lacks landing space. Keep the two-cell flight as a candidate only.

**Decision, 30 December** — In the Arch executor chat the user was asked “Do you agree to that workshop move, on condition that the lid can be opened?” and answered “Yes, this looks like exactly the right solution” (board 001bef436017). Approve the 16 cells below and surfaces at 4.0 in 13386, 13381, 13382 and 13383, two steps below 4.6 banks, conditional on opening the rock safely. Use a normal future bake only. The forge flight and waterfall are separate decisions.

**B2 delivered** — The in-memory mesh study (storage/topics/edhil-1230/mesh.md) confirms the blocked decks and banks. Its prototype leaves slivers. The ordinary loose-edge test misses the grotto leak.

**C1 pre-landing review** — FIX.2401, cave openings and dry roof protection, f3b2679f8876. Original reviewer lifted all seven findings. The 15 intrusions at the west bank and the gap south of 13361 are gone in the trial. All 608 frames were compared with an affected-frame rerun for the last correction. See storage/topics/edhil-1230/c1-resolution.md.

**Visibility cleared** — FIX.2412, underground bridge and bank visibility, c6b9c7c42ab8 on FIX.2401. The discovery mask excludes unknown occupied rooms. After merging MAPEDIT.1625, the game computes ramp reach separately so a room visible only through rock neither closes the water nor reveals rooms past it. Arch gate-fix2412-3 passed in 153 seconds with 44 Python modules and 14 headless Godot tests including graded_hall_smoke and open_rock_sights_smoke. Handover clean. See storage/topics/edhil-1230/2412-resolution.md.

**C2 handed to the coordinator** — Board 4e63fad257d2 requests mapedit/edhil-workshops @ 5a45d561bf110a9b428f2b4104aab47c92139446 for the next normal package only. MAPEDIT.1813 moves the 16 workshops and raises four water surfaces, retaining the half-width at 13381. Includes FIX.2401, FIX.2412 and FIX.2408 (floor and wall at the bank jambs). Merged with dd87acf460. All four reviews clear. The joined gate passed in 869 seconds with 46 Python modules and six headless Godot tests, handover clean. See storage/topics/edhil-1230/c2-independent.md and 2408-independent.md.

**Checks and remaining work** — The trial kept all 391 targets and restored four bank contacts with zero overlaps. The standalone placement check exited 1 solely because the spiral from 13374 up to 13357 and down on return crosses two spaces, as before. Preflight notes that case. No waiver. The two banks lost zero of 16,000 sampled sightlines after FIX.2408, down from 165. Existing problems at other cave walls and ceilings remain separate under FIX.2440 and FIX.2443.

**Landing and first look, 31 December** — Package bake1231b landed on main at a293b5b0093c with the workshop move and bank correction 3a546c042b. The Arch worker checked 33 views in one serial run with the matching world. See board ede3372625a2 and storage/topics/edhil-1230/landed-verdict-1231.md with pictures in landed-1231c/. Bank openings, water level, approaches, raised cutaway, dry grotto roof and undiscovered panel passed.

**Visual acceptance remains open** — Block walls on both decks hide the shared water. First trace those walls and the flat face across the north channel together. Require clear views of the continuous channel from 13361 and 13367 and check passage from 13386 before accepting. Then propose silver slats and chains, small blue wall lanterns and a metal panel on the bed once found. Investigate the grotto gap and closed spiral ceiling. The separate stream ground correction FIX.2474 is on a branch only in this report. Two-way walking, water movement, underside supports, panel from 13387, upper storeys, facades and performance remain unverified. D–H remain open. No additional bake or implementation released.

**Architect decision, 31 December 2026 — FIX.2486** — Approved on the board in d3dfda8e0f5d in answer to b42b48194ffc. Removing the masonry alone leaves at most 2% of sampled views reaching water. Revise ADR 0610 decision 2 only. Where the open water under a bridge continues across its side into a connected open-water room, open the rock toward that water up to the deck room ceiling. Seal the roof and ends. Keep outer sides and dry and underwater roofs closed. This selects 13361 north and 13367 south toward 13386 by geometry and connectivity. Preserve movement and Discovery. Compare sightlines, leaks and scope in memory first. Review walls and rock together with the successor ADR for the next planned bake. No extra bake.

**Visual design and review, 31 December** — The user asked “Take over more style designing please. Do some design, architecture and well, building blocks design instead of opus please” and “Do a full review of the work lately done by claude”. Codex owns architecture, building blocks, materials and placement. The Arch worker handles technical fit, implementation of released work and tests. See private knowledge d9b5198 in readings/ost-in-edhil-2026-12-29/architecture/ for the three plates, component schedule, review.md and leads.csv. The proposals do not change the live kit.

**Review decision** — Retain the layout. Compared all 391 directed targets with the landed seed, all 16 moves and four water heights. In the saved prototype the central views reach the other deck in 14 of 14 samples both ways. The grotto stays separate in a sampled horizontal section. FIX.2486 at ee7e9fa727 crashed on a narrow contact. The worker's subsequent local correction passes both reproductions. Keep the seal checks, corrected tip, movement, independent gate evidence and visual acceptance open. See storage/topics/edhil-1230/architect_{audit,field,sight}.txt. FIX.2474 ground height passed the joined gate and was submitted separately. Check the foam join independently.

**Bridge review and metalwork, 31 December** — FIX.2486 at 022ced99e1 matches the independent review correction. See storage/topics/edhil-1230/2486-final-review.md. The neighbouring stone corner intercepts the grazing ray and two other rays meet water. At body clearance 0.35 the reachable part of 13385 shrinks from 79.06 to 74.38 square units at the closed end. The stand remains and the channel stays separate. Keep the end and both bridge views in the next normal package's visual check. One landing gate authorized by board 765459c05022.

**Design study** — Private knowledge 157526c, readings/ost-in-edhil-2026-12-29/architecture/prototype. Inspect the 3D assembly in storage/topics/edhil-1230/silverwork.html. The support strips show 0.06 nominal clearance after shortening the girders 0.15 at each end. See architect_clearance.txt and architect_sockets.txt. Check the end slats against the bank and seat each hanger against the client ceiling. The Arch worker owns that feasibility check after the bridge handover. The local suspension and lantern designs remain proposals.

**Ceiling correction, 1 January 2027** — The worker withdrew 022ced99e1 after the gate. The assumed ceiling at 4.50 left a gap above the actual 4.28 trim. The replacement FIX.2486 at 521554661a puts the rock behind the trim. Targeted water probes went from 97 misses in 600 per bridge to zero. The separate ceiling smoke passed 1,805 checks. The independent reviewer cleared the corrected branch for the gate. Keep the older east-bank seam and in-game acceptance open. No dedicated bake.

**Fitted design, 1 January** — The corrected probe measured ceiling faces 3.93 above all sixteen hanger axes. The bank takes the outer 0.09 of each end slat from 7.875 outwards. The seat ends at 7.85. See private knowledge 4b8b0b3b and storage/topics/edhil-1230/silver-fit.md. Board 267aac548e18 assigns the client-only silver-clad iron suspension to the Arch worker after FIX.2486 handoff. Preserve the separate plain silver bridge 1817, fade attachments with the ceiling, keep the ironwork and collision independent. Measured rises are for this drawing only. Use the actual ceiling at each socket. Keep the proposed granite vault scoped to the channel. A broad change would also affect unrelated cellars. Lamps and vault remain design proposals.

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
