---
id: "FIX.425"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/exits"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.425 — A cave entered from water shows no entrance at all (FIX.422 left it bare): a mouth at the water's edge
## Goal and scope

FIX.422 (fix/verifier-1109-doors) stopped cave holes standing in water or under the land: a hole that is still wet after
off_water is not drawn at all (ModelFooting.hole_level(), meta `no_hole`). Caves entered from water (Underground Stream, Watery
Cave, Wet Cave behind the Waterfall) now show no entrance. They should show a mouth at the water's edge: an opening in the bank or
the rock face beside the water (as D5 answer 5 says for cave mouths: always in something), never a hole in the water and never
nothing.

## Acceptance

- A cave whose way in is from a water room shows a mouth in the nearest bank or face at the water's edge, its floor at the
  water level; a rule test on made-up land (a cave beside a stream, a cave behind falling water).
- Under FEAT.217, the mouth's look is the bake's record (edge.portal), not a client choice.

## Validation

cave_mouths_smoke, cave_hole_seat_smoke, rules_build_smoke; off-screen pictures of the three caves.

## Decisions and evidence

The rule-based choice taken in FIX.422 (nothing rather than a hole in water), noted for the user.

The rule (2026-11-09, replaces FIX.422's "nothing" path; client placement only, the look stays the bake's):

1. Any cave hole (CaveHole) still on water after ModelFooting.inset() and off_water() becomes a water mouth
   (ModelFooting.water_mouth()): the inset opening (PortalIcon.build_inset()) with the bake's leaf (inset_leaf_of():
   EdgeWays.portal_on(...).leaf), never a hole and never nothing.
2. The bank (water_bank(), pure): on 16 lines through the hole's middle, the crossings from water to dry land within
   BANK_REACH (12), dry BANK_DEPTH past the crossing and across the opening. The nearest crossing where the land rises
   CaveMouth.HOLD over the water within FACE_REACH behind it (a face) wins; else the nearest crossing at all.
3. The mouth turns its back into the bank, facing the water, its front (INSET_INTO, as the inset) at the bank's foot: from the
   crossing back toward the water (up to BANK_FOOT_REACH 4) till the land stands no more than INSET_FOOT over the water (the
   classes' shore lay up a steep bank: the first map run had 18518's front 1.8 under the land).
4. Its floor is the water level: the water's surface near the hole (GroundHeight.water_near()), else the reach of the room
   it is entered from, else that room's floor. Placement INTO_FACE at that floor; a foot of rock down to the bed where the
   land falls away under it.
5. Fallback, no dry bank within reach: the same mouth at the hole's middle, facing its room, floor at the water level, on
   its foot of rock: a mouth standing in the water's edge face (meta water_mouth "water"; "face"/"bank" otherwise).

## Handoff / resume

Updated: 2026-11-09 CET
Commit: see branch fix/423-425 (the FIX.425 commit after 82af3e594)
Implemented: ModelFooting.water_mouth_of()/water_level_at()/water_bank()/water_mouth() (the rule above); wet_at() split out of
wet_points(); seat() seats a water mouth INTO_FACE at the water's level with a foot to the bed. Deleted: hole_level()'s wet path
(meta no_hole, pieces removed). Tests: new tests/cave_water_mouth_smoke.gd (fast: stream bank, steep bank, falls pool with a low
spit, all water); cave_hole_seat_smoke drops its "nothing on water" check; cave_mouths_smoke's real-map branch now asks a water
cave for a mouth (no pit); rules_build_smoke's on-water check leaves out water mouths (their front stands at the water by design).
Validation: cave_water_mouth_smoke 27 ok, cave_hole_seat_smoke ok, portal_icons_smoke (no map) ok, test_no_client_door_look 0.
On the map, BEFORE the bank's-foot step (3.): cave_mouths_smoke ok, rules_build_smoke ok (on water 0), portal_icons_smoke ok;
entrances_smoke FAILED buried 2: wet-cave-behind-the-waterfall 18518 north (front 1.8 under the land: what step 3 fixes) and
inside-the-catacombs 5800 south (2.1; not known whether this branch or main).
Next action: verifier: entrances_smoke, cave_mouths_smoke, rules_build_smoke on the map (map runs were stopped while the verifier
held the machine); if 5800 is still buried, check it on main. Off-screen pictures of the three caves.
Blockers / unverified: the map runs after step 3; the look of a mouth on a low bank (no face) is not seen.
