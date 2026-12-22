---
id: "FIX.733"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.733 — Side land: a notch cuts a third room's stand its way's strip crosses (97983 ground seam, s1130h)
## Goal and scope

The side-land pass (bake/side_land.py, P1.8) grades each walked way across a side. When a way stays steep against held stands it
"notches": it lets go the loose stand points in the way's strip and cuts the land. Those loose points included any room's stand the strip
crosses, not only the way's own two rooms. So a notch cut into a third room's floor.

The case found: package s1130h failed verify with ground_seams 9 against fail-past 8. The new room was 97983, a rock pillar (floor 19.11)
one storey up between 97603 and 97606. The way 97603 north to 97606 passes under it, and the notch cut 2.73 into the pillar's north edge.
The stage snapshots show the dent first appears at planes.mouths, after side_land.apply.

The fix is in bake/side_land.py: `own_loose()`. A notch lets go only the stands of the way's own two rooms. Every other room's plate,
grown by OWN_MARGIN fine points (its stand's rim), stays held. A way that can only be graded through a third room stays steep:held, as on
main before.

## Acceptance

- No notch changes the land inside a third room's plate (tests/test_side_land.py: a notch never cuts a third room's stand).
- s1130h's verify: 97983 leaves ground_seams (the release bake shows it).

## Validation

python3 -m unittest tests.test_side_land: 31 tests OK. A census on s1130h's baked world found 5 of 19 notches with their middle inside a
third room's plate: 113181|113182 (113158, 113190; 3.95 deep), 120404|120406 (120444), 12518|12519 (17263), 4982|4988 (4984),
97603|97606 (97983).

Named checks: tests/test_side_land.py asserts that a notch never cuts a third room's stand.

## Decisions and evidence

The earlier blame for 97983 (b10c plate growth, s1130d/e) was wrong. s1130h had no b10c and still made the dent. The cause is this pass:
a branch that changes the land near such a way only makes its notch succeed (in main's bake, 97603|97606 was steep:held). The trigger
in s1130h was not traced further, because the rule removes the class whichever branch triggers it.

## Handoff / resume

Updated: 2026-11-30 (Europe)
Commit: caves/side-land-notch-own
Implemented: own_loose() and owners_of() in bake/side_land.py, with a rule test.
Validation: unit tests above; no bake (workers do not bake), so the package bake is the proof.
Next action: the Coordinator adds the branch to s1130h's resume.
Blockers / unverified: whether the five notches' ways now read steep:held in the bake's side_land report (more steep pairs: watch steep_after).

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: 97983 shows the rock pillar's grass top with the body on it and a stone south cliff with a ladder; the north rim is covered with boulders and seen far off, so a 2.73 notch or its absence cannot be told from these pictures.

Look at: room 97983, a low view of the pillar's north edge above the way 97603-97606, and the s1130h bake's ground_seams count

Pictures:

## Capture

Capture rooms: 97603, 97983
Look from the south at the pillar between the two rooms.
## Closed 2026-12-17 (old-bugs batch 12): fixed, the shipped world proves it

- The rule is on main: bake/side_pieces/side_land.py own_loose() and owners_of(), applied where a way is graded
  (`land.held = held & ~own_loose(land, way)`). Rule tests: tests/test_side_land.py
  test_a_notch_never_cuts_a_third_rooms_stand and test_a_notch_never_lets_a_floors_core_go.
- The verify's own ground_seams census (bake/tools/ground_census.py floor_seams(), as bake/verification/checks.py
  verify_ground() runs it) on the shipped world of 2026-12-17 (manifest key 6a001b4858b6): 6 rooms (707, 104233, 12587,
  110990, 110996, 11820). 97983 is not among them, nor any third room of the record's census (113158, 113190, 120444,
  17263, 4984) or their ways' rooms. The count is the acceptance; no picture needed.
