---
id: "FIX.394"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.394 — Dry-stone wall runs read as pale flat boxes from above (posts #9e988a)
## Goal and scope

Dry-stone wall runs are laid by the bake as chains of `post` boxes in the stone tint (#9e988a and near, the commonest of 35904 posts on main 0f2166a54). From above in sun they read as pale white flat slabs (gate 5490's neighbours, south of the road; storage/p22-s31/shots/gate-5490.png). Owned: bake/side_pieces.py / bake/side_frame.py tints and SideDraw's box for `post` runs.

## Acceptance

- From an orbit view a dry-stone run reads as weathered grey stone with variation, not a white slab; the low wall's top is not brighter than the land.
- The rule is a test on the tint (no recorded colours).

## Validation

Shots before/after at 5490 (orbit, pitch 1.2) and one field wall in first person; tests/test_side_frame.py or a sibling.

## Decisions and evidence

Seen while checking FIX.392 on main 0f2166a54 (all 431 lintels are dark there; the pale boxes are posts of wall runs, not frames). Coordinator asked for the ticket, 2026-11-08 10:00.

## Handoff / resume

Accepted 2026-11-09: the user looked in-game: "good".

Updated: 2026-11-08 (Europe/Berlin)
Commit: branch fix/394-drystone-tint (see git log)
Implemented: bake/side_frame.py wall_tint() (stone x0.62, per-piece value +/-8, warm/cool lean +/-5, channels <= 0x6e) used by side_pieces make() and the ruin/wall runs; client untouched (SideDraw draws `post` with the instance colour). Frame posts in stone enclosures keep FIX.392's colours.
Validation: tests.test_side_frame WallStone, light-lane tests, quick_gate passed; no captures. Colours show after the landing's bake; check 5490 orbit then.
Next action: after FEAT.67 P2.2 S3.3 sub-step A (coordinator, 10:00); P2
Blockers / unverified: none
