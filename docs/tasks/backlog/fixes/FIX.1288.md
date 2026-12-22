---
id: "FIX.1288"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "from 1647 looking east the far plane is land save the north-east sea band; frame_land_made_up_smoke check_far_runs passes"}
topic_plan: "self"
fast_check: "frame_land_made_up_smoke"
deep_check: "picture of 1647 looking east after the package bake"
implementers: ["873b9f1d-310f-45ef-867d-815f00dfdacd"]
landed: "29638f99f894 2026-12-20"
stage: "shots"
stage_note: "Verifier \u00b7 visual \u00b7 from 1647 looking east the far plane is land save the north-east sea band; frame_land_made_up_smoke check_far_runs passes \u00b7 capture --queue"
requests: ["MAPEDIT.1465"]
---

# FIX.1288 — Instance far plane: a side of a frame's land turns to sea to the horizon when one border point is sea (Grey Havens east, MAPEDIT.1465)
## Goal and scope

Request: MAPEDIT.1465, the user at Light Jetty 1647 (the Grey Havens), 2026-12-17: "Why the hell east is a sea? There is land! see the writings - thats cities!" (the labels Bree, Tharbad, Isengard, Moria stood over open water to the horizon).
Outcome: past an instance frame's land, the far plane carries on each stretch of border points what that stretch is: sea where its border points are a sea body's, land where they are land; each corner as its corner point. It was one answer a side: FrameLand.add_far() turned a whole side (and its corners) to sea when any single border point was sea.
Depends on: none. Related: FEAT.261 (slice 1a made the far plane; its slice 1b, the bake's per-sector intent table, is still open and would read the world beyond the border).
Constraints: AGENTS.md principle 1 (the class, not the Grey Havens); the frame's own sea (bake/side_pieces/frame_land.py lay_sea(), the world's sea mask, HAND_SEA, HAND_LAND) is unchanged.

Fact and owner: new: frame.far_plane, owner src/runtime/world/frame_land.gd:add_far.

## Acceptance

- From Light Jetty 1647 looking east, the far plane past the Grey Havens' east border is land, save the stretch where the frame's own north-east sea reaches the border (rows y -76..-82 of the frame, HAND_SEA's band), which goes on as a sea band.
- Any other frame whose sea touches a border in part keeps land along the rest of that side.

## Validation

tests/frame_land_made_up_smoke.gd check_far_runs (a sea on four rows of the east border reaches the horizon only along them; the old one-answer-a-side code fails it); quick_gate. Pictures: 1647 looking east after the package bake (game-only change; the frame land file is unchanged).

## Decisions and evidence

Diagnosis 2026-12-19 (the MAPEDIT 1471/1470/1465 worker): the Grey Havens' frame land (frame_land.bin, frame space:the-grey-havens, west 17, north -70, 35 by 26 cells) holds sea along its east border from y -76 to -82 (the north-east water HAND_SEA states, joined to the mask's); the rest of the east border is open land. add_far() took the first sea point of each side for the whole strip and both its corners, so the east strip and the north-east and south-east corners were sea out to FAR (3000 units).
Open, for the user if the band still reads wrong: whether the north-east sea band itself should end at the frame's border (the world beyond is the Lhûn's mouth or land); that needs FEAT.261 slice 1b (the world past the border), not this rule.

## Handoff / resume

Updated: 2026-12-19 (Europe/Berlin)
Commit: claude/mapedit-1471-1470-1465-973457
Implemented: FrameLand.add_far() lays each side as runs of equal border points (border_sea()); corners by their corner point. Fact row frame.far_plane. Smoke check_far_runs.
Validation: pending (test machine)
Next action: gate, hand over with MAPEDIT.1465
Blockers / unverified: no picture before the package bake

Capture rooms: 1647

## Left open by the review 2026-12-22

The code and the smoke are right by reading. Missing: the picture from 1647 with the camera stored in MAPEDIT.1465; a sea band stays in the north-east by design, so only the picture tells whether the east reads as land. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Request link 2026-12-22

the user's report is the ticket's request (requests MAPEDIT.1465)
