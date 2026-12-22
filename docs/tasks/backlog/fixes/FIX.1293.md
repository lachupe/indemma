---
id: "FIX.1293"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "01a290a3-bbc2-75e1-8f13-df40e1108778"
verification: {"visual": "Level floors have continuous support to local soil, steps reach real thresholds and both ends of a bridge meet their approaches. Preserve water clearance and elevated spans."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Measure transformed footprint corners, wall runs, doorway and deck ends on flat and sloping fixtures."
deep_check: "Prove Bree first. After approval check Tharbad mansion, both bridges and south gate including shadows, side exits and arrows."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit"]
stage: "in-progress"
branch: "feat/kit-fornost-wear-1221"
worktree: "mume3d-fornost-tharbad"
stage_note: "Prototype groundwork for ordinary standalone buildings. Use one solved house floor, yard access, fitted model bounds and final land. Preserve special objects and protected neighbouring walks. Hold gates until release clearance."
assignment: {"session": "01a290a3-bbc2-75e1-8f13-df40e1108778", "name": "01a290a3-bbc2-75e1-8f13-df40e1108778", "machine": "archalpha", "worktree": "mume3d-fornost-tharbad", "branch": "feat/kit-fornost-wear-1221", "started": "2026-12-21T03:02:27Z"}
---

# FIX.1293 — Seat houses and special structures on measured supports and connect ways
## Goal and scope

House Kit chat, 2026-12-20. “Make a proper plan, create the tickets and start working on the root causes in Bree.”
Seat houses and special structures on measured supports and connect ways. See [goal 9 and its verification order](../../../plan/house-kit-track.md#prototype-roadmap).
Depends on FEAT.689. Cases include MAPEDIT.1478, 1504–1507 and 1511–1514.
Capture rooms: 117094, 11509, 11530, 11526, 11602

Fact and owner: ground.under_point in bake/side_pieces/support.py.

## Acceptance

- Level floors have continuous support to local soil, steps reach real thresholds and both ends of a bridge meet their approaches. Preserve water clearance and elevated spans.
- Preserve other cities and the Fornost entrance. No rollout or release from this work.

## Validation

Fast check — Measure transformed footprint corners, wall runs, doorway and deck ends on flat and sloping fixtures.

Deep check — Prove Bree first. After approval check Tharbad mansion, both bridges and south gate including shadows, side exits and arrows.

## Decisions and evidence

[ADR 0439](../../../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The prototype at 204b121891 separates roofs and restores ground openings. It still shows coarse rear surfaces and uncovered special plots.
Each linked player report needs separate evidence. A passing fixture alone leaves visual acceptance pending.

2026-12-20 engine work, local prototype. 7bc9184e3a separates the retaining surface from terrain at the measured inside face. a66c64e80e moves and uniformly scales a named model with the realised room. The lumberjack’s hut previously stood 34 m from its room. The named model fixture went from two failed checks to all 22 passing.

2026-12-20, local prototype a7ed1c322c. Shared the special-object 5 by 5 survey with the instance foundation. The plot and floor remain fixed. Measure dry support below the footprint and extend masonry to it. Structure fixture passed 190 checks. Separate work remains for PortalIcon rock feet and non-plan supports referred by FIX.538.

## Handoff / resume

2026-12-20 CET. Local prototype only. Start with the focused check above. Keep open through independent review and user recheck.

## Note 2026-12-21

Prototype a56e64954f. Door and land use one shipped floor. Single ordinary entrance uses the adjoining terrace step or the yard slope at its opening. Fitted soil skips protected routes, water and conflicting claims. Stone support below exposed single model bases excludes moving leaves. Existing bake discrepancies Tool Shed 118155 -0.66m, Cosy Cabin 118164 +0.29m. Check these, sloped Small Cottage 110305 and control 118154 both ways. Diff check clean. Freeze blocks tests, bake, captures and play checks. Keep open.

## Note 2026-12-21

225c8312a3 and 79fc7947d2. Fixed two Godot compile errors in hillside joins and a slope test double. Catalogue roles shared by roof and surface now exclude tree, tent, smial and other special models from the new footing path. Latest released world scan in storage/topics/feat-633/outside-0920.json. 316 open-world sites, 84 measured individual models, four front centre offsets above 0.25 in absolute value. Barn 2248, Tool Shed 118155, mine 744 with timber house model, oak 110034. Do not equate envelope with threshold. 64 Python checks, structure and roof smoke passed. Trial still needed.

## Note 2026-12-21

Prototype f81a50c76d extends measured ground support to registered standing scenes and uses the door registry for their actual dimensions. 103 targeted Python tests passed including standalone foundations and model fitting. No trial bake yet.

## Map-edit audit 2026-12-22

MAPEDIT.919, 2026-11-17, 11509 north, Tharbad. The user: "north if flickering, like a lot". It is the same mansion as MAPEDIT.1511 (2026-12-19: "This mansion to the north also flies in the air"), which this ticket already has as a case. MAPEDIT.919 waits on FIX.796, which is done but was not checked by picture on this room. The surfaces changed after the complaint: the House Kit now builds the mansion, and the room's own archway at the north line is dropped in favour of the portal's (`bake/edges/doors.py:212-217`). The old pair of surfaces was never named. The offline census of coplanar surfaces finds nothing at 11509 and 11567, but it does not read a miniature's runtime model or props flush with a floor, so it does not clear this side. Whether it still flickers is open. Please add to the acceptance: when the seat of the mansion is checked, move the camera slowly across the north side of 11509; no surface shimmers at the threshold, the steps or the foot of the walls. If one does, name the two surfaces and their heights before changing anything. Capture lines: `north:11509:side:north`

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3: open for ordinary houses: model_footing.gd:1012 refuses houses of several rooms (10 on the world's land), and the bake half is only on feat/kit-fornost-wear-1221 (a56e64954f, 79fc7947d2, 225c8312a3, f81a50c76d). Next after FIX.1349, same land cells.
