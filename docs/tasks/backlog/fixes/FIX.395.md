---
id: "FIX.395"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.395 — Tree-room canopy clumps are one flat green; muted varied tones wanted
## Goal and scope

S3.1's canopy (bake/side_canopy.py, SideDraw `crown`) draws every leaf clump in one bake colour (LEAF 0x4b5e33), so a tree room's rim reads as flat bright-green blobs (storage/p22-s31/shots/tree-17826.png). The old per-room leaves were palette-shaded. The user wants muted, varied tones, no flat colour.

## Acceptance

- Clumps of one tree room vary in tone (seeded per clump), muted like the forest's leaves; neighbouring rooms differ.
- A rule test on the tint spread (no recorded colours).

## Validation

Shots of 17826, 17221, 106098 before/after; tests/test_side_pieces.py Canopy class.

## Decisions and evidence

Seen on main 0f2166a54 after FIX.393 brought the canopy (72 aloft rooms). Coordinator asked for the ticket, 2026-11-08 10:00.

## Handoff / resume

Accepted 2026-11-09 for the high tree kit (the user tested that kit only: "good"); the other kits' canopies unchecked.

Updated: 2026-11-08 (Europe/Berlin)
Commit: fix/395-canopy-tones (not landed)
Implemented: bake/side_canopy.py leaf_tone(): each crown clump seeded by its place, HSV round LEAF (hue -0.045..+0.035, sat 0.20-0.40, value 0.27-0.44, lower layer x0.88); limbs stay bark. SideDraw uses the instance colour as is (crown is not modelled, not UNDERGROWTH, so no lift).
Validation: tests.test_side_pieces (CanopyTones), test_side_compose, test_file_sizes, test_tiers_declared, quick_gate passed; look to check after the bake (shots of 17826, 17221, 106098)
Next action: after FEAT.67 P2.2 S3.3 sub-step A (coordinator, 10:00); P2
Blockers / unverified: none
