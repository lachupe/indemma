---
id: "FIX.778"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.796"
superseded_by: "FIX.796"
closed: "2026-12-12"
---

# FIX.778 — Cave wall shows a long straight ledge band (Troll Warrens lair 6858)
## Goal and scope

In the Troll Warrens' lair (6858, frame space:the-troll-warrens), a wall shows a long straight horizontal ledge band running the length of
the room: a straight line in nature (the user's rule: nothing natural on a straight line). Owned: bake/cave_shell/mesh.py (the wall
section and ledges, keyed on soft and fine), field.py (the long meander that keeps room sides straight).

## Acceptance

- No wall ledge or band in a cave room runs straight for more than a few metres; ledges follow the wall's wander.

## Validation

Off-screen pictures of the same views before and after, through the laptop (the picture machine).

## Decisions and evidence

Found in the Caves session's pictures of the landed FEAT.453 A+B1 (2026-12-01); the user has seen them.
Picture: <storage>/caves/pictures-453-ab1/raw/warrens-6858-eyes-n.png. The Fable review (2026-12-01, <storage>/caves/fable-review-2026-12-01/review.md, W2 and W6)
found the same sources: room sides kept within 0.7-1.3 m over 9.6 m by a 40 m meander, and an earth burrow given a rock wall's curl
and 68 % of its ledges.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: fix/cave-ledge-778
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the cause, measured: the wall is drawn in two parts, "walls" up to the rock's top (the floor plus Place.top, a level line on a
level floor) and "walls_high" above it (packing.BATCHES 1 and 3), and each part took its own normals, so the points of the cut were lit
from two directions: 52 degrees apart on average along 6858's walls (90 at worst in a test hall). That is the straight band along the whole
wall. mesh.shaded() takes the normals of the parts of one face (ONE_FACE) together where they share points; corners within a part keep
theirs. 6858's seam after: 0 degrees over 319 points. Rule test: test_the_wall_is_lit_as_one_face_across_its_drawn_cut (fails at 92
degrees without the fix).
Validation: cave shell tests; pictures of 6858 (warrens-6858-eyes-n's view) on the laptop after landing.
Next action: land; then the laptop's picture of the same view.
Blockers / unverified: the look in game. The straight room sides of Fable's W2 (a 40 m meander bending a 16 m room's side) are a separate
cause, for the wall-section rework (form.py), not this band.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/cave-ledge-778
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Covered by FIX.796 (2026-12-02)

This defect is one case of root-cause ticket FIX.796, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.796's proof must cover: when FIX.796 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.796

The ledge band of lair 6858 is a surface-registry case; recheck 6858 when FIX.796 is verified. Closed 2026-12-11 in the Track C triage: duplicate of FIX.796.
