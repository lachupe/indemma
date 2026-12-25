---
id: "FEAT.260"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Water meets shaped banks without stairs or seams and preserves built quays", "scenario": "Follow flow under the bridge from both levels and compare a still lake"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Check the mesh along a diagonal bank and a straight quay"
deep_check: "Check all baked water bodies, both bridge levels, falls and moving water through zoom"
track: "House kit track"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.260 — Continuous city rivers and shaped banks in Ost-in-Edhil, Tharbad and Rivendell

## Goal and scope

The user, 2026-12-15, asked to address water and blocks immediately outside rooms. At Ost-in-Edhil 13375 the detailed channel meets broad angular sheets with sawtooth margins. At Tharbad 11595 check the plain vertical strip under the street and the transition beneath the bridge. Distinguish built waterfronts from natural banks using the room descriptions.

Use frame.water_body (bake/side_pieces/frame_land.py, water_members) and the existing river rules from FIX.908. A connected baked body can still show rectangular sheet edges in FrameLand.sheet_quad. Trace the visible layers at each storey. Derive the bank profile and mesh waterline from the same contour. Carry depth, wet margins and flow across the room boundary. Compare the existing water_reach treatment with the frame surface before choosing the shader.

## Acceptance

- At 13375 the river joins the surrounding water without a rectangular end, sawtooth silhouette, exposed bed gap or overlapping sheets, including at a low grazing angle.
- At Tharbad 11530 and 11595 water runs into and out of the bridge at one level. The deck stays clear above it and the river remains visible when entering the room below (ADR 0108).
- Where the bank is natural, shallow water meets sloping ground with a narrow wet margin. Built quays stay straight and dry above the waterline. Never raise long banks to contain an overflowing reach (ADR 0033).
- Follow the same current across room and surrounding water in motion. Direction agrees with the readings. No colour seam, sudden ripple reset or oversized sea flecks appear on zoom. Still bodies remain still.
- Trace each river to the frame edge or a documented source or mouth. Every cataract or RAPIDS description has a fall or a recorded reason for its absence.
- Check the described bluff at Riverbluff Walk 13246 and Rivendell 7989 in profile. Preserve the bluff, gorge and valley sides and show the Bruinen continuing beyond the pier pond with the intended cascade.

## Validation

Capture rooms: 13375 11530 11595 13246 7989

Extend tests/test_frame_land.py and frame_land_made_up_smoke with a diagonal bend beside a straight quay. Inspect geometry on both sides of the wet boundary. Run tests/test_frame_water_baked.py on a fresh bake with water_rules present. A skip leaves proof outstanding. Check river ends and falls against the overlay. Repeat the [matched views](../../../plan/visuals-track.md#repeatable-views), traverse both bridge levels and record moving water through zoom. Include Rivendell and a still lake as controls.

## Decisions and evidence


Source: the instance land study `storage-notes/instance-land-2026-11-12/REPORT.md` (ThinkPad worker, 2026-11-12; design calls by Fable, user asleep), its BEFORE captures
`storage-notes/instance-land-2026-11-12/captures/<room>-play.png` and `-wide.png` (1732, 1618, 1651, 11530, 11595, 7989, 13246, 37364, 37571) and its plan-view mock-ups
`storage-notes/instance-land-2026-11-12/mockups/*.png` (sketches from frame_land.bin, mockups/mockup.py: not bakes; no heights, levels or look).
November baseline (study §5): Tharbad a dead-straight flat river band that stops at the walls and a two-tone seam down the stream; Rivendell's Bruinen a
dark rectangle ending at the pier pond, no valley or gorge; Ost-in-Edhil no river and no bluff. Known faults of the mock-ups: Tharbad's
arrows oppose (use the words, FEAT.258 step 1), Rivendell's river ends in a stub, Ost loses its bluff. Reuse: waterfalls.gd,
water_crash.gd, waterfall.gdshader (falls from overlay entries).

## Handoff / resume

2026-12-15. Refined for the [Improving visuals track](../../../plan/visuals-track.md#city-ground-and-water). Open for implementation. Use FEAT.259 ground edges and check FEAT.258 flow evidence first. Verify FIX.908 river continuity on the current bake before changing river membership.

## Refresh 2026-12-22

"Open for implementation" is out of date: slices landed on 2026-12-20 (ace0344461, 7bd9832dfd, 5a242ec059), also for FEAT.259 (city ground). Next: compare the acceptance with the current bake and list what is left.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
