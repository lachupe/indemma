---
id: "FIX.2496"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House Kit Halls"
verification: {"visual": "Player and opening door clear the eave on the approach and return. No seam or clue on undiscovered fronts."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Clip actual exterior roof hulls against each approach. Compare thresholds, openings, plinths and roof extents. Include thatch 101801 and hood 104817."
deep_check: "Confirm signed rise and terrain on both sides, concealed fronts before and after discovery, full cutaway and roof joins on the matching build."
track: "House kit"
implementers: ["House Kit Halls", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "in-progress"
branch: "fix/2496-doors-eaves-0101"
worktree: "mume3d-hk-halls"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit Halls", "machine": "archalpha", "worktree": "mume3d-hk-halls", "branch": "fix/2496-doors-eaves-0101", "started": "2027-01-01T15:29:59Z"}
---

# FIX.2496 — Keep country house eaves above the entrance walk without revealing hidden doors
## Goal and scope

The user asked “You concentrate on the architecture and building blocks, and have them implement your first two designs.” House Kit Rivendell found low eaves during the follow-up audit of the registered outside plans. The issue is the roof over the actual approach. A visual obstruction and a collision are separate findings.

Fact and owner — house.whole_house, tools/house_lab/whole_plan.py. Coordinate with Arch House Kit and the concealed-front work before regenerating. No edits to the running package.

## Acceptance

- Prove clearance by clipping roof planes against the approach, including both edges of the usable opening. Cover the full width of wider gates, secondary approaches, actual signed ground rise and camera in the final check. Do not infer this from wall height alone.
- Preserve the threshold, exit owner, leaf size, window count, foundation, interior size and roof footprint. Continue the wall and lining to the roof without gaps or floating trim. Keep existing roof damage, cover and pitch. Check multiple rooms and shared ridges together.
- No local cut or gable at an undiscovered exit. Check every front from both sides and in every state. Preserve the existing short eave at 110528 and the entrance hood at 104817.

Capture rooms: 101801, 104817, 110528, 99026

## Validation

At 15326f9d2e, run PYTHONPATH=.:tools python3 -B ../storage/topics/buildings-study-1231/pasture/next/headroom.py on Arch. The isolated first pass compares the primary roof to a level sill across 0.60 m and 1.10 m strips. It does not evaluate hillside collision. Use the matched scheduled build for the walk and the reverse view.

## Decisions and evidence

At 101801 the underside of the thatch drops to 1.6562 m. Eighteen of 48 primary fronts fall below the 1.70 m figure. Four more are below their 2.10 m door leaf. 104817 is the counterexample to a simple lowest-vertex rule. The hood protects the path even though both outer drips are low. Evidence in storage/topics/buildings-study-1231/pasture/next/clearance.csv.

The architect proposes raising the wall plate continuously where necessary. Test a 2.15 m minimum on a level approach as a design study, with extra clearance for taller openings or raised ground. Avoid a special hood revealing a concealed entrance. Do not raise a separate roof mesh off its walls.

## Decision 2027-01-01, a stated overhang stays

The architect, 2027-01-01, passed on by House Kit Rivendell: "Keep the authored short overhang on 110528 as FIX.2496 specifies, lift only what remains above the casing. Treat explicitly authored overhangs as fixed through the shared rule. Preserve the west light, east stove, and north doorway." Every other eave gives way first, by a fifth of its reach at most.

## Handoff / resume

Updated 2026-12-31 CET. Design study only. The game has no fix for this ticket yet. Recheck with the next joined plans and regenerate through the owning house builder. Continue under the House kit track.

## Note 2026-12-31

Arch House Kit New accepted for following bake after joining pasture and both house fixes. Continuous plate trial 30/30 above 2.15 m with unchanged measured opening anchors, leaves, glass, plinth and roof footprint. Private knowledge study/instance-review-1231 @ 65f6f8a, studies/house-kit-2026-12-31/architecture-review/next/README.md. Secondary exits, shut sides and actual ground must be checked before applying.

## Decision 2027-01-01, the look comes before a fixed headroom

The user, 2027-01-01, passed on by House Kit Rivendell: “I guess ratio is more important. Let the whole miniature look good, door very recognisable, but not necessarilly full person size”. This replaces the 2.15 m minimum and the word clearance target above. No plate is raised only to reach a height. Each front is measured against its own visible opening, jambs, top casing and door panel, with the sill fixed and the roof fringe counted. A roof that covers them is mended by the smallest amount, as one change of wall, lining and roof, without a local hood. The width of the walked doorway in the game stays as it is. Where the walking figure or the camera meets a roof is reported apart.
