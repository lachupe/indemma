---
id: "FIX.785"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.797"
superseded_by: "FIX.797"
closed: "2026-12-12"
---

# FIX.785 — A house with no seat gets no model: the bake drops a hand-named house model silently (7 rows: 21446 the elven boathouse, 972, 1151, 18265, 5284, 7816, 110813)
## Goal and scope

The user (REQ-49, relayed by the Coordinator 2026-12-02): "We generated a nice elven boathouse and I saw it placed in game. Now it's gone
again. WTF. FABLE THIS TOO". Found in the FIX.659 pictures (972 west: no hut at all) the same night.

bake/building_fronts.py seats a house front by one rule (ADR 0163): outside its doorway, slid along the side, else "inside, against the wall",
else the row's `no_ground` and NO model (FIX.659's last resort). On main 925d2c9e6 seven rows of 289 stand no model (mouth_seats.json):

| row | piece | size | why (the row's `no_ground`, after "no spot outside ...: ") |
|---|---|---|---|
| 21446:east | house (the elven boathouse, REQ-49) | 10 x 8 | outside: another's land (water); inside: water under the model |
| 18265:west | house (hand 3.85 x 2.1) | | inside: no footprint (2.1 deep is under LEAST 4.0) |
| 5284:north | tower (hand 8 x 8) | | both: another's land (a walk, a door or a stand area) |
| 7816:east | hut (hand 7.2 x 6.62) | | both: it would make a cliff of its own (14.0 / 12.4 down) |
| 1151:east | house (Shelter, hand 10.4 x 10.38) | | inside: the room's core lies 1.0 from its side |
| 972:west | hut (A Small Hut) | 7.2 x 5.63 | inside: the room's core lies 1.0 from its side |
| 110813:south | hut (Rundown Entryway) | 7 x 6 | inside: another's land (MAPEDIT.1321 gives the room half a cell more) |

The user sees a house he saw before vanish with no word anywhere: the class is "the bake drops a front's model silently".

## Acceptance

- One rule at the source (the Coordinator, 2026-12-02): the bake never drops a house front's model silently. It seats it, or the bake's
  check fails naming the row and its reason (a release with a dropped front does not land).
- How it seats the seven is a design call (Fable, through the Coordinator): see "Question for the user".

## Decision

Option (a), the Coordinator's mechanism call, 2026-12-02 (its rule of 01:30: "the bake never drops a hand-named model silently; it seats it
or fails the check with the reason"). Limits: the water rule reads the front's kind from its words (boathouse, mill, pier house) and nothing
else; each step of the seating order gets a rule test; count before and after how many of the 7 seat and how many other rooms move.

## Question for the user (answered above)

Decided by Fable while the user is away (the user: "For decisions contact fable"). Options, recommended first:
(a) Seat in order: outside, slid, inside against the wall, then inside at smaller shares down to the piece's own least size, then a seat
    in the room's middle with the room's walks laid round it; a front whose kind belongs on water (a boathouse, a mill, a pier house: its
    words) takes water under it. What still finds none fails the bake's check with its reason.
(b) Only fail the check (no new seats): every such row becomes a map edit or a smaller hand size before the release lands.

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Handoff / slices

Slice 1 (2026-12-02, fix/house-seat-1202, Cities session):
- Dropped from (a): the seat in the room's middle with its walks laid round it. It puts a house in its room's walkable core, which ADR 0163
  forbids (the user, 2026-11-28: "inside against the wall only as the last resort, clear of the core"; verify's house_core fails on any).
  The Coordinator agreed (2026-12-02): ADR 0163 wins; a middle seat is a question for the user if it is ever wanted.
- Step (1): a front's model shrinks no further than LEAST, or its own depth where it is already shallower (building_fronts.least_of(): seat()
  and rim_seat()); 18265 W's hand 3.85 x 2.1 house was refused at full size. Rule test: test_a_front_shallower_than_least_keeps_its_own_depth.
- Step (3): the release fails on any front with no model but those known with their ticket (house_faults.KNOWN_NO_MODEL: 21446 E, 1151 E,
  972 W, 5284 N, 7816 E, 110813 S); data/count_bands.json house_no_model fail 0 (was report only). A known row is a KNOWN line in the verify.
- Not yet: step (2), the water rule by words (a boathouse, a mill, a pier house stands over the water at its doorway, no land laid). It is a
  second problem: besides the bake, the game's ModelFloat (a model over water reads as floating over the bed) and rules_build_smoke's "on
  water" check must take such a front. Slice 2, own branch.
- Counts: before 7 rows with no model (main 925d2c9e6). After: 18265 W should seat (the rule test), the 6 others are known; the package bake's
  verify (houses on the land, no_model) gives the measured count. No other row's seat changes: least_of() is LEAST for every model 4 or more
  deep, so only models shallower than 4 seat differently.

Slice 2 (2026-12-02, fix/house-water-785, on slice 1): the water rule by words. A house front whose house room's words (its name and
description, the map's) name a boathouse, a mill (a water mill, never a windmill) or a pier house (building_fronts.WATER_HOUSE, mark_on_water())
takes the usual seats first; where none holds on land and water lies at its doorway, it stands there over the water at its own size, its
front on the line, no land laid, its row `on_water` (no `no_ground`). The game marks its model BuildingFront.ON_WATER: the float rule
(tests/model_float.gd) measures it against the water's surface (its doorstep room's floor), as a free rock in the water; rules_build_smoke's
"on water" check accepts it. 21446:east (Hythe on the Celebrant 21921: "designed to house a variety of slender boats and barges") leaves
house_faults.KNOWN_NO_MODEL. Rule tests: test_a_house_its_words_stand_over_the_water_stands_there_last, test_the_water_words_and_their_mark.
After the bake: rules_build_smoke and the release's houses no_model line; a picture of 21446 east.

2026-12-02 (package water785 failed one band: "seats: building fronts whose door is over 0.5 from the room side: 8 (at most 7)"): the new row
was 110813 S, now seated inside against the wall a fine point short of the line (BACKS, back 2.25: ADR 0163's last resort, MAPEDIT.1321's
bigger room). The census flagged any door over 0.5 from the side while the seat rule itself puts doors there (BACKS, GAPS, COURSE_GAP): the 7
counted before were all such positions. One rule now: seat_census.seat_rule_door() reads building_fronts' positions; a door off its side
by anything else is the fault. On water785's world (<storage>/release-keep/20261202-050810.4WAc/land): door 8 before, 0 after; the band's base
lowered to 0 (it only falls). Not a raised limit (AGENTS.md: a ratchet rises only by the user's word).

## Covered by FIX.797 (2026-12-02)

This defect is one case of root-cause ticket FIX.797, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.797's proof must cover: when FIX.797 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.797

A model-per-place slice; FIX.797 landed three slices of it and carries the rest. Closed 2026-12-11 in the Track C triage: duplicate of FIX.797.
