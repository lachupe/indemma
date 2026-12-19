---
id: "FIX.673"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "530540787089 2026-12-17"
stage: "user"
branch: "fix/673-coast-stands-back-1217"
stage_note: "verified by shots 2026-12-19: yes: no sea shows inside the dry rooms. 1122 Harlond East Gate (1122-close, 1122-play-east) is dry sand and rock with the water held west behind its shore; 1365"
---

# FIX.673 — Sea texels of the coast classes show as water through dry rooms (1122 Harlond East Gate, 1365)
## Goal and scope

No texel of the sea inside a dry room of the world: the coast stands back from every dry room with a wandering shore, the water
kept under decks, bridges and rooms of water ([ADR 0414](../../../adr/0414-the-coast-stands-back-from-every-dry-room-decks-bridges-and-rooms-of-w.md)).
Owned: bake/land/land_blend.py stand_back(), its call in bake/land/land_stage.py, the release check in bake/verification/checks.py,
fact row `land.coast_stands_back`.

## Acceptance

- After the bake, the release verify's `dry_plates_sea` is 0 (82 on the world of 2026-12-17).
- 1122 Harlond East Gate and 1365 show sand, no water, round the gate model.
- The Lhun coast strip north of the Grey Havens (1122 north to 221) is a shore along MUME's water rooms, its outline wandering
  where it meets open sea; the water rooms of the gulf, the shallows and 110637 Broad Pier (a deck) keep their water.

## Validation

tests/test_coast_stands_back.py (made-up coast: no sea in a dry rectangle, decks/bridges/water rooms/lakes untouched, the shore off
the cells' lines, the check finds the faults before and none after). A replay of the rule on the shipped classes (plates as rooms):
82 rooms, 328 sea texels taken back, `dry_plates_sea` 82 -> 0. Pictures after the coordinator's bake: 1122, 1365, 248, 231 and a
Lhun coast overview.

## Decisions and evidence

- The user, 2026-12-17: "Coast stands back (Recommended)"; the shader-only option rejected. Added: "But keep in mind the rooms where
  you can wander. This exceptions at the golf of luhn, about 2 rooms of the actual coast" (ADR 0414 quotes both).
- Census of the 83 plates (the 82 dry ones and Broad Pier), with words and exits: `<storage>/ticket-analysis-1216/coast-673.md`. The rooms one can be in
  out in the gulf two rooms off the coast are of water terrain; Broad Pier is a deck: all kept by facts, no room list.
- 74 dry plates hold lake water (not the sea): left, outside this ticket.

## Handoff / resume

Updated: 2026-12-17
Commit: fix/673-coast-stands-back-1217
Implemented: the land-stage rule, the release check (`dry_plates_sea` at 0), the fact row, ADR 0414.
Validation: see above; gate on the branch head.
Next action: the coordinator's package bake, then pictures of 1122, 1365, 248, 231 and the Lhun coast.
Blockers / unverified: the look on the baked world (no bake by workers).

## Request and captured context

Found by the A3 houses worker, 2026-11-27, from the FEAT.271 verifier's words at 1122 ("water showing through the sand floor beside the elven building", ticket-shots/2026-11-26-2004/FEAT.271/1122-close.png). Diagnosis (Opus, read-only, data/world of 11-27): classes.bin marks the whole of x 984-996 within 1122 (CITY) and 1365 (FIELD) as sea (blue, sea_mask set); the ground there is only 0.0-0.3 over sea level. Origin: the Arda coast classes (tools/world_bake.py ~836-847). `clear_footprint_classes` (bake/land_blend.py:54) clears water only under space footprints, never under dry rooms; planes_faces.py ~1819-1827 then keeps the sea texels.

Fix at the source: clear the sea class under every dry-terrain room's own floor, as under spaces (one rule), with a map-wide detector (dry room texels classed sea) as a ratchet to 0.

Capture rooms: 1122 1365

## State 2026-12-17 (old-bugs batch 11): still in the data; a design call before the fix

- classes.bin on the shipped world of 2026-12-17: 1122 (62,-76) blue [[255,255],[255,245]], 1365 (62,-77) [[255,35],[255,0]].
- Map-wide (surface.json plates against the sea mask made from classes.bin by bake/land/sea.py): 90 dry plates hold sea in their rect,
  53 wholly; nearly all on the Lhun coast north of the Grey Havens (x 61-70, y -49 to -77: 224-256, 899-971, 1132-1150, 104366, 104368,
  114566): Arda's sea covers a strip of dry rooms two to four rooms wide. None of the 90 is a deck or a bridge plate.
- Code unchanged: clear_footprint_classes() (bake/land/land_blend.py) clears water under spaces only; carve_coast's `protected` only
  stops the carve; the planes stage keeps sea texels (bake/planes/planes_faces.py, `pc.sea`).
- Why sand shows water at 1122: the land shader takes the sea out under a drawn room (room_share, world_terrain_body.gdshaderinc), but a
  built cell is left out of room_share, and 1122 carries the elven gate model.
- The proposal above (clear the sea under each dry room's floor) alone leaves square land patches in the sea for the 53 rooms (the
  far tiles read classes.bin too) and needs the deck and bridge facts the land stage does not read. Recommended: a land-stage rule "the
  coast stands back from a dry room", carve_coast's wandering outline in reverse, decks and bridges keeping their water, with a ratchet
  to 0 on dry plates holding sea; one bake, and the Lhun coast's look changes (pictures of 1122, 1365, 248, 231 and an overview).
  Waits for the coordinator's yes to that visible change.

## User decision 2026-12-17

Asked: the Lhun coast north of the Grey Havens, where Arda's sea covers a strip of 90 dry rooms (53 whole), 1122 showing water
through its floor. Options: a land-stage rule "the coast stands back from a dry room" (wandering shore, decks and bridges keep their
water, ratchet to 0, one bake, the whole Lhun coast strip changes), a shader-only change at 1122's gate model, or leave it open.
The user chose "Coast stands back (Recommended)". Implement the land-stage rule; the shader-only option is rejected.
The user added: "But keep in mind the rooms where you can wander. This exceptions at the golf of luhn, about 2 rooms of the actual coast".
The rooms one can wander about two rooms out from the true coast of the Gulf of Lhun are exceptions: the coast does not stand back
for them, and they keep the water MUME describes, decided from the rooms' own terrain or words, never from a list of ids.

## User confirmation 2026-12-17

Shown the census reading (water rooms of the gulf keep their water; the 82 dry trail, field, brush, beach and island rooms get land
under them), the user asked: "But you do sync with the room descs, right? Not sure redo everything into a shore?". Answered: the rule
follows each room's own terrain and words; rooms keep their own look, only the sea under them goes, water rooms, the Broad Pier and
lakes keep their water. The user chose "Go ahead (Recommended)".

## Verification 2026-12-19: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.673/2026-12-19-1122-play-east.png
- <keep>/finds/after-pictures/FIX.673/2026-12-19-1122-side-east.png
- <keep>/finds/after-pictures/FIX.673/2026-12-19-1122-overview.png
- <keep>/finds/after-pictures/FIX.673/2026-12-19-1122-close.png
- <keep>/finds/after-pictures/FIX.673/2026-12-19-1365-play-east.png
- <keep>/finds/after-pictures/FIX.673/2026-12-19-1365-side-east.png
- <keep>/finds/after-pictures/FIX.673/2026-12-19-1365-overview.png
- <keep>/finds/after-pictures/FIX.673/2026-12-19-1365-close.png
