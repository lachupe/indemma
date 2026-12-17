---
id: "FIX.1233"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1233 — A way down whose climb is drawn in the room below shows no opening in its own floor (118101 Top of an Enormous Yew, MAPEDIT.1407)
## Goal and scope

Request: MAPEDIT.1407 (2026-12-08, room 118101 Top of an Enormous Yew), the user: "also no opening for exit down". Listed in
the FIX.1008 pack; the user, 2026-12-17, on the pack: "Please, be careful with the old bugs. They might be fixed, might be
solved in a different way or non-existant anymore" and "if the ticket is rally atill open (fiz is needed) the worker should
fix it". Checked on main 2026-12-17 (FIX.1008 "Check 2026-12-17"): still real.
Outcome: the end of a way down that does not draw its own climb (the bake's `arrow: true` end: the pair's other room draws the
ladder, stair or hole) shows where one goes down in its own floor: an opening at its spot, the climbed piece's head seen in
it, so the room's floor no longer reads as whole with only the glyph over it. The drawn end and its one glyph stay as they are.
Depends on: none.
Constraints: one record per way in the bake, the game only draws it (FIX.795); the way's one marker is the glyph (fact
way.mouth); a shell_cut end keeps the cave shell as the one drawer of its opening.

Fact and owner: way.vertical, owner bake/ways/placed_ways.py:records (PlacedWays.one_drawer() picks the end that draws;
the other gets `facing_way: arrow`, and way_encode.py writes `opening_off` only for `drawn_room_end()` ends, its GDScript
twin way_records.gd the same).

## Acceptance

- 118101 Top of an Enormous Yew: an opening for the way down at its spot (4.45, 0), the ladder from 117903 seen in it.
- Every arrow-only way down (134 ends on the 2026-12-17 data: 98 linked columns, 36 side-by-side pairs) has an opening record,
  checked by a rule test over the bake's way records, not by a list of rooms.

## Validation

A rule test in the ways bake tests: an end with `arrow: true` and no `ground` way carries an opening; quick_gate. Pictures of
118101 and one side-by-side pair after the next bake.

## Decisions and evidence

- 2026-12-17 (FIX.1008 check): data/world/ways.json.gz on main: 118101 down is `arrow: true`, `column: 117903`, support tree,
  no `opening_off`; 117903 up draws the ladder (`opening_off` +-0.95, reach 4.6).
- Proposal, not decided: the opening's look follows the drawn end's kind (a hatch-less hole in a deck or platform, the
  irregular ring in natural ground), from WayMouth as for a drawn end.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: nothing
Validation: none
Next action: find where an arrow-only end could carry its opening (way_encode.py and way_records.gd), then the drawer.
Blockers / unverified: whether the user wants the ladder's head seen through the opening or only the hole; needs a bake.
