---
id: "FIX.226"
kind: "fix"
status: "parked"
priority: "P2"
area: "fix"
legacy_id: "FIX.226"
owner: "unassigned"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
track: "House kit track"
---

# FIX.226 — A Great Hall (34276): a stretched, shattered rock band between the wall's cornice and the vault
## Goal and scope

The user, 2026-10-16, in first person in A Great Hall (34276, Moria), looking up past the columns, with a
screenshot (`storage/captures/great-hall-band-20261016.webp`): "What is this texture up there?" Between the wall's
carved cornice and the vaulted ceiling (dark ribs in a grid) runs a band of large triangles with a rock texture
stretched and smeared across them, reading as shattered shards, not as Moria's hewn stone. Find which code draws
that band: the rock above a room's built walls, a room ceiling's rock rib or the instance surround's rock. Make it
read as hewn rock that matches the hall, or not drawn where the vault meets the wall.

## Acceptance

- In 34276 (and the other Moria halls that share it) nothing between the cornice and the vault shows stretched
  triangles; the rock there reads as hewn stone or the vault meets the wall.
- The user's look in first person.

## Validation

A focused check on the band's mesh (UV density or no such piece in a built hall), then tools/quick_gate.sh with
the touched smokes; the user's look.

## Decisions and evidence

Filed by the coordinator from the user's screenshot; the drawing code is not yet identified.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

Capture rooms: 34276

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the pictures of A Great Hall 34276 are top-down with no ceiling, showing columns and walls only; the band between the wall's cornice and the vault cannot be seen from above.

Look at: First person in 34276 looking up past the columns: is the band between cornice and vault hewn stone (or gone), not stretched shattered rock.

Pictures:

## Investigation 2026-12-24 (no runs allowed)

Cause not established; no code changed, nothing run (no Godot, tests, bake or screenshots). Read in code and baked data: 34276's wall pieces (side_pieces.bin) top at 4.15, posts at 4.4, no rock piece among them. By the code the room vault springs at about 3.93 (RoomCeiling.standard_edge) and rises from there, with west and east open, so it gives no open band over the north or south wall, and its material is flat colour with value noise (not a stretched rock picture). 34276 and 34277 are not cave shell rooms; 34278, two cells west, is (cave_shell.bin, frame space:moria), so the west view down the hall ends in shell rock. Untested candidates: the instance surround's rock seen through a gap, shell rock of 34278 seen over 34277, the ceiling of the chasm room 34275 at the east end. Next: in the game at 34276, look up and note the compass direction of the band; hide the instance surround, the cave shell and the ceilings in turn to see which one removes it. The capture named in the ticket (great-hall-band-20261016.webp) was not found.

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked. Cause unknown, its screenshot not found, no picture of today shows a band up there; 34276 is no cave and by the code has no open band (see Investigation). Stage 1a: stand in 34276 first person looking up east, west, north, south, then close or build at the cause. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).
