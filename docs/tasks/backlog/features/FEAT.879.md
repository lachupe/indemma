---
id: "FEAT.879"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Moria"
verification: {"visual": "Three road profiles read from the west and all returns", "scenario": "Walk all routes continuously and check the return arrow"}
topic_plan: "docs/plan/moria-junctions.md"
fast_check: "Compare bidirectional way records and swept clearance at Copper Road and Switchbacks"
deep_check: "Traverse each gate both ways with crowd, camera and stops on a reviewed build"
track: "House kit"
implementers: ["8d4accec-9c08-5e32-94ed-04f5d44ea98e", "Moria"]
stage: "in-progress"
branch: "feat/moria-western-fork-1228"
worktree: "mume3d-moria-fork-1228"
stage_note: "The user, 28 December 2026: 'And start building'. Job 1: a general great way piece and a look stage in the real game light, with the fork and a narrow shaft stair. Base: main 98a5503365 with fix/dwarf-ribs-1228, feat/dwarf-memorial-1228 and fix/blue-marble-28. integration/house-kit-bake-1228c left out: it conflicts with the marble stair in kit_stair.gd."
assignment: {"session": "8d4accec-9c08-5e32-94ed-04f5d44ea98e", "name": "Moria", "machine": "archalpha", "worktree": "mume3d-moria-fork-1228", "branch": "feat/moria-western-fork-1228", "started": "2026-12-28T20:35:56Z"}
---

# FEAT.879 — Moria western fork — three monumental gates for the descending, level and rising roads at 34347
## Goal and scope

The user, Moria session on 28 December 2026, following the three junction comparison

> Use instances where it makes sense and simplifies reading areas or may be connecting very complex pieces, but please - start with the proposed monumental plan of the junctions as you proposed.
>
> Write it down as a plan.
> Very detailed, though open for further research for claude.
> With steps and expectations.
>
> Look into this as architector.
> Define it and the let claude implement it.

Begin with [the western fork](../../../plan/moria-junctions.md#first-delivery--western-fork-j2). One continuous vaulted hall in 34347. Make all three choices visible from 34348. No instance required. Keep every exit and discovery rule. The Hwain avenue, Long Stair and full east shift are separate work. See ADRs 0583, 0500, 0479, 0567.

Fact room.hand_position belongs to tools/place_by_hand.py:apply. Trace the way and floor owners before implementing the client.

## Acceptance

- Facing east from 34348, recognise left down to 37873, level east to 34346 and right up to 37399 by the floors and openings. Preserve the guardroom 34375 to the north.
- The approach and each return have continuous footing, headroom and the same safe crossing. Match the entire 18.4 descent and the rise via 37399. The current return arrow from 37399 needs a physical connection.
- No new arrow, exposed hidden way, collision or change of MUME topology. Recheck the Copper Road crossing, the uphill bend and the west and north returns.

## Validation

Capture rooms: 34348 34347 37873 34346 37399

Compare way records in both directions. Sweep the full width including structure and camera, then run one reviewed in-game trial covering all approaches, crowd stops and return paths. A standalone walk study cannot close the ticket.

## Decisions and evidence

[Architectural brief](../../../plan/moria-junctions.md) and reviewed measurements in `<storage>/moria-atlas-1228/junctions/`. The J2 paper move alone repairs zero estimated jumps. Test the connector itself.

## Handoff / resume

Updated: 2026-12-28 UTC
Commit: ledger 404760d254a3, client study base 98a5503365
Implemented: architectural plan. Standalone trial in progress in `<storage>/moria-atlas-1228/fork/`.
Validation: paper review only. No game trial.
Next action: review the west approach and all returns before a client worktree.
Blockers / unverified: real clearance, stopping positions and arrows.

## Note 2026-12-28

Claude built and independently reviewed the western fork as an offline WebGL study in <storage>/moria-atlas-1228/fork/ (index.html, README.md, Moria-fork.zip). Supersedes in-progress note. 23 checks pass including returns and guardroom. Next Claude client worker: read docs/plan/moria-junctions.md and fork/README.md. Sweep real shells at 95073 (0.1 spare) and 38025/38026 (0.2) before modelling. Compare 3.5 vault vs reroute. No client placement, Godot run or arrow repair yet. Keep open.

## Clearance against the real bake, 28 December 2026

Client step 1, clearance, read offline from the shipped bake of 28 December (script `<storage>/moria-atlas-1228/fork/real_rooms.py`). Nothing changed, nothing run in Godot. **The tight spots do not block the fork.** 95073, 38025, 38026, 38029 and 37433 are all wall-kit rooms, not part of the rock mesh. Under a room one storey up, a kit ceiling stops 0.12 below that floor (`room_ceiling.gd` `shape()`: `LEVEL_HEIGHT - STOREY_GAP`, 4.48). 154 pairs of Moria rooms already stand exactly 4.6 apart. So: - 95073 under 34348 (0.1 in the study) is today's ordinary stack in the same cell. The trial does not change it. - The left road under 38025 and 38026 needs a clear height of 4.48 or less. The study's 4.4 fits; neither a 3.5 vault nor a reroute is needed for the rooms themselves. Still open: camera, tall creatures, and whether 4.4 looks low. - 38029 above the bend (0.54) and 37433 over the right road (0.4) exceed the usual 0.12. **What does block it: nothing in the game draws a long road between two storeys.** - A way's piece spans one storey. 34347 down to 37873 is a 2.4 x 5.0 slope drawn 4.6 deep for a real 18.4. - The window draws one storey range of a frame (docs/current/world-streaming.md). 37873 is four storeys down, 37399 one up. - No overlay field or bake record was found for a road with bend points. The plan's "authored connector data" does not exist yet. - 37399 has its return arrow because the piece belongs to 34347 (`drawn_here` false, `facing_way` arrow). A floor shared by both rooms would remove the cause. **Nearest existing work:** feat/moria-broken-stair-1224 @ a19f243606 has a general rule for a room that stands on its own piece (`src/shared/map/piece_floor.gd`: floor line, crowds, fights, patrols, fleeing, with a smoke test). It has never run in the game and is behind main. **Recommended build.** Hall 34347 with both first stretches as one piece: left to its bend (z -9.3), right to 37399 (z 4.6), all on one floor line from `piece_floor`. Beyond the left bend the road is out of sight of the hall, so the change of storey can happen there, with the lower stretch drawn from 37873's side to the same bend. To prove: the walk crosses that bend without a visible jump. This differs from the plan's full single sweep and must be judged against "no teleport in the middle of a flight". Also for the first look: the words name lamps in pairs but not whether they burn. The study lights them; docs/plan/moria-design.md keeps dead lamps dark.

## Look trials, 28 December 2026

Branch feat/moria-western-fork-1228 @ 1f94ba656b, nothing in the map yet. Pictures of the fork (ramp and steps versions of the right road), the Endless Stair at 38003 and Durin's Bridge at 34275 in <storage>/moria-fork-1228/shots/r4/. great_way_smoke: 121 checks pass; quick_gate not run since acfbf21e66. Waits for: the user's look, and ramp or steps for the right road (the room words say ramp). Known small faults: dashed dark seams at the lowest treads, a split through the guard door's keystone. Before the map: two reviews, a piece that spans several storeys, the walk over the bend, and a base refreshed after House kit Rivendell's merge.

## Western fork r4 cross-review, 29 December

Design review at 1f94ba656b, not a closing review. Read <storage>/moria-atlas-1228/fork/review-r4.md and <storage>/ered1228/moria-review/geometry.txt. Dwarven kit found all four rib crowns seated. Fix guard key and coincident lamp brackets. Steps miss Switchbacks by +1.4. Keep ramp as reference, provide level stop at +4.6 in either variant. Resolve exposed ramp sides, guard offset and actual west stop sightline. Verify full route and stops independently of generated floor. R4 only stages geometry, no map wiring. Refresh after Rivendell before handover. No new Godot or gate run in review.

## Ramp decision and normal camera views, 29 December

User to Moria: Yes, keep the ramp with a proper landing. Let Claude fix the issues, coordinate with dwarven kit. Let me see the result from the actual western approach and all three return ways with the normal game camera. Supersedes open ramp/steps choice. R5 isolated on feat/moria-fork-r5-1229 from 1f94ba656b. Visual trial, no landing.

## Western fork preview and integration follow-up

Western fork preview feat/moria-fork-r5-1229 @ d1a9abf47a from 1f94ba656b. Claude retained ramp, level 4 m at +4.6 and hewn stone verified with kit owner. 102 smoke checks passed. High camera 34348/37873/34346/37399 PNGs /home/aza/mume/storage/rented/results/feat-moria-fork-r5-1229-1229-025318-2253355 compared with /home/aza/mume/storage/rented/results/feat-moria-fork-r5-1229-1229-021121-1626537. See ../storage/moria-fork-1228/r5/{cut,cuthigh,final}.md. HOLD landing. For integration refresh dependencies and solve cutaway in game (preview has its own capped walls and trial paired lights), distinguish down vs up sooner from west, check tread seams and lighting, test side lanes, live footing and 37399 return, topology and both directions. Two renderer errors after capture. Keep explicit hewn selections per kit.

## Next preview, keep ramp and landing

Keep the ramp and landing. But where is the monumental dwarven architecture? Let Claude work with dwarven kit on this. I want to clearly see which way goes up and which goes down from the west. Show me the same four views again. Where are the details? Defiled parts? ruined parts?

## Size of the places, the user on r4, 29 December

The user to Claude session Moria, 29 December: "I mean, it looks ok, but the places are not big, are they? Durins bridge chasm withcdarkness is good. Align with the house kit session, for reviews and planning". Measured: the High game camera shows about 24 units of floor across and 16 ahead, and nothing above about 3 high at 10 ahead, so the 13.7 crown is never seen and the 16 deep hall reads small. Proposed to the plan owner (01a2bd47): size through floor depth and dark edges, not height. Fork work continues on feat/moria-fork-r5-1229 under 01a2bd47; feat/moria-western-fork-1228 is history.

## Monumental fork, same four stops

Western fork architecture preview feat/moria-fork-r5-1229 @ 08c2060fc1. Four same High stops /home/aza/mume/storage/rented/results/feat-moria-fork-r5-1229-1229-051852-678458. 108 smoke checks passed. Claude used kit profile guidance, retained central ramp and level +4.6 landing, left lintels descend, right side stairs rise, new carved faces, one vandalized, broken warden and inlays artistic proposals. See storage/moria-fork-1228/r5/{monument,depth,dep1,dep2,depview}.md. HOLD integration. Address side step footing, cutaway and neighbour clearance, lamp mounts, flat-looking stripes, readability of dark left and faces, renderer teardown errors, inherited gpu_readback in Sheet.seated (board 1e549068264c), size warning, routes and 37399 arrow before landing.

## Guardians and five views

Yes, let Claude work on these with dwarven kit. Less diamonds, much bigger guardians, more convincing ruins. Keep the ramp and landing. Show me the same four views and one from the junction itself looking east. Take more inspiration in images, looks for more variation in detail, but distinctive dwarven style

## Note 2026-12-29

The user, 29 December 2026: "Also this square tile set used everywhere is NOT correct. Moria walls are hewn, polished and porcessed stone - align as well" (ADR 0589). Applies to this fork: road floors, wall blocks and the hall's square flags.

## Five guardian views and shared Moria guide

Fork guardians/ruin preview feat/moria-fork-r5-1229 @ 997b43c743, five High views including 34347 east in storage/moria-fork-1228/shots/r6. 111 smoke checks pass. Preserve the 4m landing at +4.6. Hold map integration. Follow docs/plan/moria-art.md ledger 58a98f9ed04f and matched kit proof before changing stone. Remove floor seams, give charcoal breaks rough lighter facets, expose falling floor before darkness, seat weapons and refine cutaway/attachments. See storage/moria-fork-1228/r6/shots.md. Prior integration blockers stand.
