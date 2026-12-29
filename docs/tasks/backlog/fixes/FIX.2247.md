---
id: "FIX.2247"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit track"
verification: {"scenario": "At the 12 reported rooms the figure is seen, what stands in the way is faint, nothing goes away whole"}
topic_plan: "self"
fast_check: "tests/see_through_smoke.gd"
deep_check: "17 views of reports-run.sh on the rented machine"
implementers: ["House kit", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
landed: "7b72cea6457f 2026-12-29"
stage: "live"
stage_note: "Missing to close: an independent review; camera unclear: the text of FIX.2247 names MAPEDIT.1677; say whose request it is with task_index.py set FIX.2247 --request=ID, or --drop-request=ID --note=WHY where it is only quoted; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 planned: scenario \u00b7 At the 12 reported rooms the figure is seen, what stands in the way is faint, nothing goes away whole"
---

# FIX.2247 — One rule for what stands between camera and player: new house walls, crowns and roofs fade as the old walls did, none stays solid and none vanishes whole
## Goal and scope

Request: the user's words are under "Request and evidence" and in the twelve reports (MAPEDIT.1677, 1684, 1704, 1710, 1712, 1713, 1722, 1735, 1736, 1737, 1740, 1742).
Outcome: one rule for what stands between camera and player, for new house walls, roofs, crowns, upper rooms and city walls alike. The gate of MAPEDIT.1704 goes on in FEAT.902.
Constraints: ADR 0311, ADR 0501, ADR 0092.

## Acceptance

- At every reported room the figure is seen, and what stands in the way is faint.
- No wall goes away whole because it stands in the way.
- The roofs of the building the player is in open together.

## Validation

tests/see_through_smoke.gd; the 17 views of storage/topics/old-kits-1229/reports-run.sh on the rented machine; a look by the user.

## Request and evidence

Request: the user, 2026-12-29: "Roofs that stick ... lack of transparency or disappearing walls"; reports that night at 3856 ("the wall is not transparent either"), 3864 ("but this wall goes away completely"), 17855 ("the char is fully covered by non-trnsparent wall"), 17857, 5093 ("the roofs are hidden even for the nearest of them"), 11543. Measured counts, cause and split: storage/topics/old-kits-1229/PLAN.md (census.py, visible.py, OLD-KITS.tsv).

## 29 December: review

First build fix/see-through-1229 @ 17bcf45c85 held by review (storage/topics/old-kits-1229/REVIEW-SIGHT.md): 3864 fixed by code; 11598 and 17857 not; a second lid rule for instances remains; five reports unproven. Going on as fix/see-through2-1229 on main alone, with a probe naming what stands between camera and player.

## 29 December: the user widens it

"The see through is a general problem for some places. Not just the ones i mentioned in the ticketa". The measure is a sweep of the whole map (tools/sight_probe.gd, sweep mode): views where something solid hides the player, and views where a building piece vanishes, grouped by cause; before and after. Acceptance: no cause left unexplained, not only the nine reports.

## 29 December: first measurement

tools/sight_probe.gd on main and on fix/see-through2-1229 @ d7e2da1013, 138 rooms: building causes identical before and after, so the branch does not yet solve the general problem. Proven causes: floors of the storey above stay solid (11593, 11599), some crown finishes ignore the cut-out (11596, and 3864 on the branch), side walls hidden though not in the way (14 of 138 rooms). Results: storage/rented/results/fix-see-through2-1229-1229-035443-3437426/probe.

## Engine run on the fix

b6c4bc3320: 8 of 8 smokes pass. The probe reached about 130 of 200 sampled rooms in its time. Still blocked: house walls at 107061 and 107062, roofs at 9188 and 1020, cave tops at 22633, 37350, 37377, 41080, 115425, a chimney shaft at 111035, some props. The same run on main is under way for the comparison. Causes of the rest are being traced on fix/see-through3-1229.

## Causes of the rest

One general fault found and fixed on fix/see-through3-1229 @ c7060f58e6 (not run in the engine): the great tower of the Chimney in Moria was never tested against the line of sight. The cave tops may be a fault of the probe, which takes the highest opacity of a whole mesh; roofs 9188 and 1020, the soil at 3141 and the wall at 14424 are open. The probe is being made exact, then one run over these rooms with pictures. Details: storage/topics/old-kits-1229/SIGHT-REST.md.

## Main against the fix, same rooms

100 rooms common to both runs. Rooms with a piece solid in the way, or a wall gone in the way without a mark: 21 on main, 21 on the fix (the same ones). Blocked rows by a building 38 to 34. The fix changes reported places (floor overhead at 11599, the back wall at 3864), not the general problem. Next: walls hidden without being in the way (inside only 29 rooms, put away 45, off line about 33) are tested for real holes.

## Possible holes

fix/see-through3-1229 @ a52eca1cb1: Chimney tower fades, a door hung after the fade asks for a new pass, the probe judges the surface hit and names the rule that hid a wall and whether anything stands in its place. By reading, walls hidden as inside only (side_kit_draw.gd upper_inside) or put away (side_draw.gd) can leave real holes; not counted yet. In review, then sight/rest-run.sh.

## The rule that hides walls

fix/no-wall-holes-1229 @ c1ba56f609 (not run): an upper wall that only shows from inside stays drawn when the lid that should draw that edge is off. Open: sides with a door or way frame, and walls put away with their storey (side_draw.shown_tile), which may need the bake. In review. Counting run hk-sight-rest is queued.

## Review of the rule

fix/no-wall-holes-1229 @ c1ba56f609 is ready for the engine run: no walls appear over a figure in the lower room, no double walls. The baked world has 942 inside-only edges in 488 rooms. Still open: walls put away with their storey, seen from a stair below; needs a baked fact per edge.

## Before and after

Before: hk-sight-rest on 817b7fc5c1. After: hk-holes-after on fix/no-wall-holes-1229 @ 903fac3e44, the same 100 rooms, with 18 pictures and timings in Bree. Compare with storage/topics/old-kits-1229/sight/compare-holes.py. Walls put away with their storey: at most 13,088 upper edges in 5,249 rooms, likely about 3,840 in 1,119; design in SIGHT-REST.md, not built; decide after the count.

## First part handed over

fix/see-through2-1229 lands inside feat/tower-bodies-1229 @ 89a646a233. The ticket stays open for the walls that go missing.

## Run over 100 rooms, before

817b7fc5c1: 9 of 9 smokes; 100 of 100 rooms. Holes in clear sight, own room or building: 20 pieces in 9 rooms, nearly all cave gateways, where an opening belongs; the pictures of 103174, 110143, 119728, 1671, 1765, 37515, 7574 and 115999 show closed walls. Settled: the cave tops were a probe fault; the Chimney tower at 111035 fades. Still covering the figure in pictures: soil at 3141, trees at 107061 and 107062, the wall in front at 93651, a pillar at 34063, stairs at 16350, a rock at 104827. NEW FAULT, blocks landing of fix/see-through3-1229 and fix/no-wall-holes-1229: a solid black panel at 111185 (door-arrive.png, door-wait.png), not in the two earlier pictures of that view. Pictures: storage/topics/house-kit-1228/pictures-see-through-rest-1.jpg and -2.jpg.

## Tharbad river rooms

On request of the Rivendell/Tharbad session (MAPEDIT.1593, report 84): 11596 under the Weapon Shop 11556 joins 11593 and 11534 in the overhead checks. On main and on the fix the shop's roof opens, but its wall and the water surface still cover the figure.

## Second fix measured

903fac3e44 over the same 100 rooms: missing pieces in clear sight 20 before, 20 after, 9 rooms, all by the same rules (10 by mask_kits, cave gateways); the fix changes pieces of other buildings only (1930 to 1839). 18 pictures (storage/topics/house-kit-1228/pictures-holes-after.jpg): in the attic, bedroom and Bree tower rooms the figure is in clear view, front walls faint, no wall missing. The seven smokes did not run (launcher blanked their names). The measure does not show what the user sees; the next sweep asks per room whether anything opaque covers the figure.

## Reports joined 29 December

The user's words by room, each to be looked at after the fix. Stays solid over the figure: 11593 'cannot see my char now due to the upper room', 11599 'also cannot see through the room here', 11596 'this building is also not going transparent', 3856 'the wall is not transparent either', 17855 'the char is fully covered by non-trnsparent wall', 102574 'new buildings are not transprent though'. Vanishes whole: 11598 'the walls disappear completelly in this case though', 3864 'but this wall goes away completely', 11543 'When entering the nice, massive gate. The actual gate disappears. Feels awkward. Lets discuss'. Roofs: 5093 'All this houses are treated as separate units, the roofs are hidden even for the nearest of them', 5704 'the roofs could also open up completelly', 3764 'again, no other roofs open up'. Former tickets MAPEDIT.1677, 1684, 1704, 1710, 1712, 1713, 1722, 1735, 1736, 1737, 1740, 1742 (pictures under these numbers in keep/finds/request-pictures).

## 29 December, evening: pictures of the reports on tonight's package

integration/bake-1229-1300 @ db18f09153, rented machine, 17 views, no script error; the world data is still the old bake. Pictures: storage/rented/results/integration-bake-1229-1300-1229-174322-3759115/pics.

- The figure is clearly seen at 5093, 5704, 11596, 11598, 11599, 3856, 3864, 17855, 17857, 102574 and 3764; the wall in the way stays as a faint one.
- 11593 (MAPEDIT.1710) is not solved: the storey above is see-through, but its layers add up to a white slab and the figure is hardly seen.
- 11543 (MAPEDIT.1704): the gate stays, but the figure under it is hidden by the front of the gate; only the edge of its ring shows. How the gate should behave is the user's to say.
- 5093 and 3764 (MAPEDIT.1677, 1742): neighbouring roofs stay closed here. Tonight's bake joins these rooms into one building; look again on the new bake. 5704 (MAPEDIT.1684) is not in the list of joined buildings.
- At 11598 water stands inside the room.

Next: the same views on the new bake, then 11593.

## Note 2026-12-29

11593 cured on fix/see-through4-1229 @ 8a559241d7: the white slab was the upper room's Shade sheet, drawn once its shadow was switched off (PieceSurfaces); it now stays unseen under every see-through room. Engine run: 8 of 8 smokes, 9 pictures; storage/topics/old-kits-1229/slab-pictures/sheet.png. Open: 5704 (question to the user: roofs beyond the choked hall), 5093 and 3764 on the new bake.
