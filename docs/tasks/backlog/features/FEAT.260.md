---
id: "FEAT.260"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.260 — Instance land 3: rivers in frames: water_reach look with flow and shore fade, rivers running on through Tharbad, Rivendell and Ost-in-Edhil
## Goal and scope

Steps 5 and 6 of the study's order.
5. Frame water look (game, + bake, M): water_reach.gdshader on frame sheets (depth-tested shore, thin/deep colour, wet band, flow ripples
   from vertex colour), a baked flow plane, a shore fade; the room water and the band water share one level and one material. Today the sea
   sheet uses sea_surround.gdshader (no foam or depth), rivers and lakes water_surface (no flow, no fade).
6. Rivers and gorges (bake+hand, M): rivers run on through the city (under Tharbad's bridge 11530/11595) and out through the band's edge;
   Rivendell's valley sides and a cataract (a fall entry); Ost-in-Edhil's bluff face at "Riverbluff Walk" 13246 from its words.

## Acceptance

- Every sheet has a flow or is still by its kind; no seam between room water and band water; no giant sea flecks at wide zoom.
- No river ends inside the band unless at a named source or mouth; every cataract/RAPIDS word room has a fall entry or a reason.

## Validation

preview_bake.sh with one capture of Tharbad 11595, Rivendell 7989 and Ost-in-Edhil 13246; the river-end and fall checks as python tests on
frame_land.bin and the overlay; quick_gate.

## Decisions and evidence

Source: the instance land study `storage-notes/instance-land-2026-11-12/REPORT.md` (ThinkPad worker, 2026-11-12; design calls by Fable, user asleep), its BEFORE captures
`storage-notes/instance-land-2026-11-12/captures/<room>-play.png` and `-wide.png` (1732, 1618, 1651, 11530, 11595, 7989, 13246, 37364, 37571) and its plan-view mock-ups
`storage-notes/instance-land-2026-11-12/mockups/*.png` (sketches from frame_land.bin, mockups/mockup.py: not bakes; no heights, levels or look).
Today (study §5): Tharbad a dead-straight flat river band that stops at the walls and a two-tone seam down the stream; Rivendell's Bruinen a
dark rectangle ending at the pier pond, no valley or gorge; Ost-in-Edhil no river and no bluff. Known faults of the mock-ups: Tharbad's
arrows oppose (use the words, FEAT.258 step 1), Rivendell's river ends in a stub, Ost loses its bluff. Reuse: waterfalls.gd,
water_crash.gd, waterfall.gdshader (falls from overlay entries).

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: after FEAT.259
Blockers / unverified: none
