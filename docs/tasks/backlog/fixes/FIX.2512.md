---
id: "FIX.2512"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-rock"
verification: {"visual": "Pale streaks run down the rock wall west of room 107778 and on no wall whose words name none"}
topic_plan: "self"
fast_check: "tests.test_side_rim"
deep_check: "door and side smokes with a picture of room 107778 west"
requests: ["MAPEDIT.1063"]
stage: "in-progress"
branch: "mapedit/rock-bake-0102"
worktree: "bugs-rock-0102-8bd7ea"
assignment: {"session": "75624235-bf03-4a6b-bbab-62597aee6bd6", "name": "bugs-rock", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugs-rock-0102-8bd7ea", "branch": "mapedit/rock-bake-0102", "started": "2027-01-02T08:01:10Z"}
implementers: ["75624235-bf03-4a6b-bbab-62597aee6bd6", "bugs-rock"]
review: {"reviewer": "rock-review", "model": "opus", "day": "2027-01-02", "sha": "4e60126732", "verdict": "land", "check": ["side_rock_faces_smoke"], "source": "storage/topics/bugfix-0102/rock/review-0102.md", "topic": {}, "recorded_by": "unregistered"}
---

# FIX.2512 — Rock walls: pale mineral streaks where the room's words name them (107778 west)
## Goal and scope

Request: MAPEDIT.1063, "rocks are not representing enough". The text of room 107778 says of its west: "There seem to be
small cracks high up on the rock wall, and the rock beneath these are covered in white streaks."
Outcome: the wall keeps its rock and its shape and wears pale mineral streaks that run down from high up. Only walls whose
words name white streaks get them; every other rock wall stays as it is.
Depends on: the closed rock wall of MAPEDIT.1063 (branch mapedit/cave-door-0101).
Constraints: a look of the rock itself, as material through MaterialLibrary, not pieces set before it. No room list: the
words decide.

Fact and owner: the look of a side's rock pieces; the wall's words are read in `bake/side_pieces/side_rim.py`.

## Acceptance

- From the ground west of room 107778 the streaks read as mineral stain on the rock, from near and from a player's distance.
- No streaks on a wall whose words name none; the wall's pieces, their places and heights stay the same.

## Validation

tests.test_side_rim for the word rule (streaks named, not named, denied), tests.test_side_families for the catalogue, and a
picture of 107778 west near and at play distance.

## Decisions and evidence

- Three forms as geometry were built, looked at and dropped: dark columns (a modelled piece ignores its tint), white boards,
  white spikes.
- `side_draw.gd` `piece_mesh` dresses a modelled piece either by its catalogue surface (`house_dressed`) or `in_palette`;
  neither knows streaks. It needs a streaked rock material in MaterialLibrary and a mark that carries it from the word rule
  to the piece (a variant or family in `data/props/side_families.json`).
- A new family also touches the lists in `side_pieces.py`, `side_rise.py`, `side_draw.gd` and the side rock ratchets.

## Handoff / resume

Updated: 2027-01-01
Implemented: nothing; the wall stands as plain cliff rock.
Next action: make the streaked material and look at it on one cliff piece before the word rule is added.
Blockers / unverified: needs the side pieces baked again once the rule is in.

## Views

Capture rooms: 107778

## Cause and work, 2027-01-02

Cause: nothing carried the streaks a room's words name to the look of its rock. Now bake/side_pieces/side_rim.py streaked_sides() finds the sides whose words name pale streaks on rock (not denied, not far off), and the cliff piece of such a side (family lip_crag) draws its streaked variant: the same model in the palette's rock with streaks in its shader. Laid offline over the whole map: 6 pieces, all on 107778 west. Checks: tests.test_side_variants.StreakedRock, tests.test_side_rim.PaleStreaks, side_rock_faces_smoke (green). Branch mapedit/rock-bake-0102, needs the bake.

## Independent review 2027-01-02 · 4e60126732 · rock-review

- reviewer: rock-review
- model: opus
- day: 2027-01-02
- sha: 4e60126732
- verdict: land
- check: side_rock_faces_smoke
- source: mapedit/rock-bake-0102
- recorded_by: unregistered

## Independent review 2027-01-02 · 4e60126732 · rock-review

- reviewer: rock-review
- model: opus
- day: 2027-01-02
- sha: 4e60126732
- verdict: land
- check: side_rock_faces_smoke
- source: storage/topics/bugfix-0102/rock/review-0102.md
- recorded_by: unregistered
