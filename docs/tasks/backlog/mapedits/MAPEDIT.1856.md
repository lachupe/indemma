---
id: "MAPEDIT.1856"
kind: "mapedit"
status: "open"
priority: "P3"
area: "geometry/presentation"
renamed_from: []
owner: "bugs-rock"
verification: {"visual": "The Great Hedge closes the east side of 104165 as high as the north side, with no gap at the corner"}
topic_plan: "self"
fast_check: "tests.test_side_pieces"
deep_check: "side smokes with a picture of room 104165 east and north"
stage: "in-progress"
branch: "mapedit/rock-bake-0102"
worktree: "mume3d-rock-0102"
assignment: {"session": "75624235-bf03-4a6b-bbab-62597aee6bd6", "name": "bugs-rock", "machine": "archalpha", "worktree": "mume3d-rock-0102", "branch": "mapedit/rock-bake-0102", "started": "2027-01-02T09:26:56Z"}
implementers: ["75624235-bf03-4a6b-bbab-62597aee6bd6", "bugs-rock"]
review: {"reviewer": "rock-review", "model": "opus", "day": "2027-01-02", "sha": "4e60126732", "verdict": "land", "check": ["test_side_pieces.py"], "source": "storage/topics/bugfix-0102/rock/review-0102.md", "topic": {}, "recorded_by": "unregistered"}
---

# MAPEDIT.1856 — Trail along the Hedge 104165: the east side has no exit but may look walkable

## Request

Rooms: 104165 Trail along the Hedge, its east side (to 3413 west); 103415 south and 109502, 3957, which the same words rule reaches.
Expected result: the Great Hedge goes round the corner its words describe ("bends from west to south here") and closes the east side as it does the north.

## Acceptance

- On the east side of 104165 stands the Great Hedge, as high and as closed as on the north side, with no gap at the corner.
- The exits of 104165 stay open and every room whose words name no bending barrier keeps its sides as they are.

## Validation

Capture rooms: 104165
The east side, the north side and the whole room.

## Edit and acceptance

Cause: the side plan already lays a hedgerow on 104165 east, but only the sentences that name a side decide how it looks. The
words name west and south, the two ends of the bend, so the east side never heard "great" and got the loose low form.
Fact and owner: side.what_stands, bake/side_pieces/side_compose.py (round_the_corner). A barrier that bends from one side to another
stands on the two sides outside that bend, as 109502 says of its rock wall. No hand row.
Undo: revert the commit on mapedit/rock-bake-0102.

## Result and handoff

Branch mapedit/rock-bake-0102. Needs a bake. Over the whole map the plan changes on two edges, both of 103415 (south becomes
hedgerow instead of bramble, and the words and joins of its east side), whose words name the hedge as well.

## Found 2027-01-01

Found by the reviewer of MAPEDIT.679, from the baked pieces, no picture yet. Room 104165 has no east exit and its words say the Great Hedge 'bends from west to south here', but on the east side stands only scattered low thicket, tops 5.72 to 8.63 against a floor of 7.60. Wanted: the hedge goes round the corner and closes the east side as it does the north (lowest top 2.56 over the floor there). First a picture of 104165 east and north. Needs a bake. Source: storage/topics/town-reports-1231/REVIEW-landed2.md

## Views

Capture rooms: 104165

## Cause and work, 2027-01-02

Laid offline over the whole map: the east side of 104165 now has 14 hedge pieces with tops 1013 to 1060 (raw), the north side 1016 to 1054; before, the east stood at 585 to 861. 103415 south became hedge where it was bramble and rock. Check: tests.test_side_pieces.HedgeRoundACorner.

## Independent review 2027-01-02 · 4e60126732 · rock-review

- reviewer: rock-review
- model: opus
- day: 2027-01-02
- sha: 4e60126732
- verdict: land
- check: test_side_pieces.py
- source: storage/topics/bugfix-0102/rock/review-0102.md
- recorded_by: unregistered
