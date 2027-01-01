---
id: "FIX.2468"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_wall_owners.py passes with one case per class and no laid piece changes"}
topic_plan: "self"
fast_check: "tests/test_wall_owners.py"
deep_check: "bake.tools.house_walls_census before and after on one world"
landed: "4b39e5256a80 2027-01-01"
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2468 — Wall owners know town walls, open-air buildings, planned houses and rooms outside town frames
## Goal and scope

Request: the user, 31 December 2026: "B) properly assigning walls?" and "I guess double check everything" (relayed by the lead, 14fb6c796d25); the lead made this the one writer of the wall owner rule (1e37ad7269fd).
Depends on: FIX.2463
Fact and owner: side.house_wall_owner, bake/side_pieces/wall_owners.py:WallOwners

Follows FIX.2463; source: House Kit New's list of 31 December 2026, message a6338db197a3, reports <storage>/topics/bree-check-1231/{world,lorien,vale,dol-guldur}/REPORT.md. Measured on the world of the bake1231b bake (45f5fd1905): 1154 judged sides, 268 without an owner.
1. A town's own outer wall is an owner (24 sides, all in Tharbad).
2. A room that is itself built under the open sky is its own class, reported apart and never called right by the rule: the face says cause building, built, by the room itself (205 sides measured, see Decisions; the first estimate was about 121). A garden or terrace walled by a hand style falls in the same class, so its walls stay a finding.
3. The planned houses of data/house_kit/street_plots.json are owners on the side they stand on (11499 east, 11523 west, 11527 east), only for the width the game draws the house with, like every other house since FIX.2463; a wall that runs past it reads too_long.
4. Sides that rest on the town ground alone are their own class (42).
5. The census also counts built sides of rooms outside town frames (2916), as a report, not as a ratchet. No wall is opened, removed or moved by this ticket; the laid pieces stay the same. Not here: hand rows and planned houses in the cities (House Kit New); room_town.gd street_plot() dropping a planned house silently.

## Acceptance

- The house walls census names each of the five cases by its own class.
- No piece the bake lays changes.

## Validation

Test only: tests/test_wall_owners.py (one case per new class), the census on one world before and after (every side keeps its place in the count, none disappears), and a lay in memory of Rivendell, Tharbad and the Grey Havens with 0 pieces changed.

## Decisions and evidence

House Kit New's list and the lead's order, both named above. Work starts after FIX.2463 is handed over.

- built_open is 205 sides, not about 121: the face test (cause building, built, by the room itself) also takes the hand-walled streets, gardens and terraces of the Grey Havens. The scope puts hand-walled gardens and terraces in this class, so they stay a finding.
- A room that is a building itself is never the town's outer wall, also where its words name the city wall (the lead, 31 December 2026, after the review; this overrules an earlier word that these two were fine). So 1611 north and 1612 north in the Grey Havens are built_open. Words only stand in for the main storey: 11574 east in Tharbad needs them.
- Width of a planned house (the lead, 31 December 2026): the plot rows give no width, so the rule uses what `RoomTown.street_plot()` draws: the 16 m lot less `inset_m` at each end, times 0.85 unless `fill`. 11499 and 11523 are 13.6 m, 11527 is 10.2 m.

Evidence, one world (b9cf47c4), branch at e177dfc2f2 against f0d799a23b; the same 1154 sides both times:

| Class | Before | After |
|---|---|---|
| owned | 830 | 813 |
| built_open | - | 205 |
| too_long | 48 | 50 |
| town_ground | - | 42 |
| no_owner | 268 | 36 |
| two_owners | 8 | 8 |

Owners named: ring 24, street plot 3 (11499 east owned; 11523 west 1.2 m and 11527 east 5.8 m too long). Stepped: 9, unchanged. Outside every place: 2916 built sides, 228 with a house wall, reported only.
Lay in memory of Rivendell, Tharbad and the Grey Havens: 10515 pieces, 0 changed. Files: <storage>/topics/raised-decks-2457/rule-2468/.
tests/test_wall_owners.py: 47 run, OK, 1 skipped (the ratchet test, no baked world in that worktree). The ten breaks the review found untested now turn it red, tried one at a time in a scratch copy.

## Handoff / resume

Implemented: all five cases, fix/2468-wall-owner-classes-1231 at e177dfc2f2, on top of FIX.2463 (f0d799a23b)
Review: land after fixes, judged at 38f09d42ed, <storage>/reviews-1230/review-2468-wall-classes.md. Findings 1 and 3 are fixed in e177dfc2f2; finding 2 (the copied house width) is FIX.2472. The fixes themselves have had no second review
Not done: full gate, landing
Next action: gate, land after FIX.2463, then cut tests/house_walls_ratchet.json on the landed world. Until then the ratchet test is red on that world; from this ticket 11523 west and 11527 east join too_long

## Handover 2026-12-31

Not started at that time; the state is above. Handover in <storage>/topics/raised-decks-2457/HANDOVER-1231.md.

## Note 2026-12-31

The 13 sides left by the joined branch are listed in tests/house_walls_ratchet.json with a reason each; new list kept_past_house excuses only a wall longer than its house (4b39e5256a on integration/cities-0101).

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
