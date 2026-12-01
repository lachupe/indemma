---
id: "FIX.635"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/round-2@737c48dcf"
stage_note: "verified by shots 2026-11-27: 16026 east: no roofed arch over the water any more; the cave mouth is a rock mound on the bank with two wet boulders as a ledge before its opening. Still seen i"
---

# FIX.635 — Roofed dark arch standing over water at 16026
## Goal and scope

Looking east from 16026 a dark arch with a pagoda-like roof stands over water (captures 2026-11-24). Identify the entrance/gem and why it sits over water with that roof; fix by rule.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: 2026-11-27 (Europe/Paris)
Commit: fix/round-2 (R2c), see the stage line
Implemented: round 2 (R2c): the free rock from open water stands on its own wet rock with a ledge before its opening (below).
Validation: cave_mouths_smoke (waterline: every free rock from open water has a ledge out of the water), entrances_smoke,
placement_contract_smoke, stairwell_icons_smoke, rules_build_smoke pass on the shipped world (game-only change, no bake).
Pictures: storage/tmp/round2/R2c/final/16026-eyes90.png, 16026-play.png, 16026-playE.png, 16026-wide.png; a bank way up for
comparison 12721-*.png.
Next action: the coordinator's package; the verifier looks at 16026 eyes east.
Blockers / unverified: the pale stepped water wall south of 16026 is another cause (below), not fixed here.

## Cause and fix (round 2, 2026-11-27)

Cause: on main 16026 E has no pocket: mouth_seats.json `unlaid` "a walk across" (band mode: the cell east is 16159, the Rocky
Prominence, whose own way west into 16026 crosses the same side line, so every seat is another's walk). A way into a cave from open
water with no pocket is CaveMouth.stands_in_water()'s free rock, which stood with its opening AT the waterline and nothing before it
(the user's "boat-height hole", 2026-11-16): the dark arch straight onto the water the verifier saw. Same class: every unpocketed
cave way from open water (13448 N, 110692 E, 12181 N, 3157 N ...).

Rule (decided by the worker, Fable unavailable, 2026-11-27): a cave's mouth from a room of water with no pocket has ONE drawing,
BankMouth.build() (the FIX.636 bank way up's): the rock on its own wet rock, its sill never under BankMouth.LEDGE_SILL over the water,
and a LEDGE before its opening at the sill (two flattened wet boulders, LEDGE_OUT into the room): its ground. The second path
(build_knob + WATER in CaveMouth.build_cave) is gone. Also: ModelFooting.knob_on_land() seats the rock's base, not the wet rock under
it, at the water (the bank ways' sill had stood UNDER too high), and bank_to_shore() runs only for a bank way up (it pushed the free
rock 8 units into 16026). Test: tests/cave_mouths_smoke.gd waterline() (a ledge out of the water before each free rock).
Not done: seated water mouths (a pocket whose threshold is the water, 17 of them, e.g. 15674 E) still open on their water; if the
verifier finds those bare too, that is the land stage's (bake/mouth_land.py), a follow-up.

The pale stepped water wall just south (16026 at 8.71, 16027 "At the Bottom of a Waterfall" at 10.48, 16028 at 9.73): the step
between two water rooms' reach levels, drawn as a cascade sheet along the fine grid's 2-unit cell line, hence its stepped zigzag.
Not this cause (water reach levels and the water step sheet); left as it is, worth its own ticket if the user minds it.

## Acceptance 2026-11-27: broken

The user's words (tools/accept.py, 2026-11-27-0018.json):

> still the same

## Cause and fix (round 1, 2026-11-27)

Cause: the way 16026 E into the Troll Caves is a hand's way (portal `by: hand`, icon `cave`). DoorLook.piece_of() gave a hand's way its icon
literally, piece `cave`: the free cave-door model (a dark arch under slab "roofs") stood in the stream, and with no `cut` piece no mouth was
seated (mouth ""). Every other cave way of the map is `cut`. Same class: 108901 N and 118876 W (the three hand cave ways).

Rule: a hand's way whose icon is the cave is a cave's mouth like any (piece DoorLook.PIECE_CUT): the land stage seats it (16026 E now
`rock_face`, 108901 N `outcrop`, 118876 W `fissure`). Test: tests/door_look_smoke.gd (piece table row "a hand's cave").

Pictures (preview bake, land): storage/tmp/round1/R1a/final/16026-eyes90.png:
a rock mouth in the bank's rock face at the water, no roofed arch. Before: storage/tmp/round1/R1a/final/before-16026-eyes90.png.

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The pagoda-like roof is gone, but looking east from 16026 the rock knob's dark cave mouth still opens straight onto the water: there is no shore or landing in front of it, so it is still a dark arch over water, which is the user's 'still the same'. The fix's handoff note is an empty template, so nothing says which entrance or gem this is or what rule changed.

Look at: room 16026, the east side: the dark mouth in the boulder knob at the water's edge. Does it have ground in front of it, or should it face the land? Also check the pale stepped water wall across the river just south of the player.

Pictures:
- <storage>/ticket-shots/2026-11-27-0424/FIX.635/16026-play-north.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.635/16026-play-south.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.635/16026-overview.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.635/16026-close.png
