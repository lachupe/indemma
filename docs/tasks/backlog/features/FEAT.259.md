---
id: "FEAT.259"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Ground detail and natural slopes continue beyond streets while built edges remain sharp", "scenario": "Cross thresholds and switch storeys without gaps or buried paving"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Round-trip mixed ground and compare a slope with a retaining wall in the mesh fixture"
deep_check: "Rebake and compare street edges, footing, storeys and fallback in both cities"
track: "House kit track"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.259 — City terrain between rooms and beyond streets in Tharbad and Ost-in-Edhil

## Goal and scope

The user, 2026-12-15, reported “the ugly terrain blocks, also in the cities” and “the empty spots, water, blocks right outside etc.” They excluded the Prancing Pony picture and redirected the comparison to Ost-in-Edhil and Tharbad.

At Tharbad 11530 the paved street borders a flat olive rectangle. At Ost-in-Edhil 13246 the detailed ground stops abruptly. At 13303 check exposed ground between ruins. Trace each visible surface before changing it. Keep building placement and the inn layout separate.

FrameLand draws broad soil tints on flat runs and upright faces at height changes. InstanceSurround supplies DETAIL_NONE. Carry the local ground class through the bake, blend soil, grass, gravel and rock into the adjoining room and shape natural slopes across grid boundaries. Keep steep authored cuts. FEAT.260 owns the shoreline and water.

Preserve frame.land_height and frame.land_rock in bake/side_pieces/frame_land.py (make and inside_rock). Register any new ground classification once. The November schema number and shader names are proposals. Check the current file reader, reuse existing terrain materials and measure bake time and bytes per frame.

## Acceptance

- At 11530 the open plot has a legible ground surface up to the paving. No plain rectangular patch or soil drawn over the street remains.
- At 13246 and 13303 grain and ground cover continue past the last detailed room. No natural material boundary follows a straight grid line for more than one cell.
- In profile, a natural incline crosses cell edges without a repeated flat tread and vertical riser. Exposed faces show their earth or rock material, including at the bluff.
- Built steps, walls and foundations keep their intended edges. Walking both ways across a threshold leaves no gaps, buried paving, floating props or flicker when changing storey.
- Compare frame size and bake time with the same input before and after. Record the fallback appearance and frame cost under the track checks.

## Validation

Capture rooms: 11530 13246 13303

Extend tests/test_frame_land.py with adjacent ground classes, a diagonal slope and a built retaining edge. Check class round trip, boundary runs and unchanged room footing. Extend frame_land_made_up_smoke to inspect the actual mesh across the slope and the retained wall. Run instance_surround_smoke for the fallback without frame land. Use the [matched views](../../../plan/visuals-track.md#repeatable-views) to inspect seams that data tests cannot see.

## Decisions and evidence


Source: the instance land study `storage-notes/instance-land-2026-11-12/REPORT.md` (ThinkPad worker, 2026-11-12; design calls by Fable, user asleep), its BEFORE captures
`storage-notes/instance-land-2026-11-12/captures/<room>-play.png` and `-wide.png` (1732, 1618, 1651, 11530, 11595, 7989, 13246, 37364, 37571) and its plan-view mock-ups
`storage-notes/instance-land-2026-11-12/mockups/*.png` (sketches from frame_land.bin, mockups/mockup.py: not bakes; no heights, levels or look).
Reuse (study §3): ground_surface.gdshaderinc, mountain_surface.gdshaderinc, slope_light, edge_wander, face_kinds.py families. The world
clipmap is not reusable (another lattice, world-box textures).

## Handoff / resume

2026-12-15. Refined for the [Improving visuals track](../../../plan/visuals-track.md#city-ground-and-water). Open for implementation. Check FEAT.258 coastal inputs before changing shared shore data. Hand the common bank boundary to FEAT.260.

## Refresh 2026-12-22

"Open for implementation" is out of date: slices landed on 2026-12-20 (ace0344461, 7bd9832dfd), also for FEAT.260 (city rivers and banks). Next: compare the acceptance with the current bake and list what is left.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
