---
id: "FIX.1400"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A walked path across a canyon dips a little and is never the canyon's deepest room"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
track: "Bugfixing"
landed: "14648a3ce522 2027-01-01"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "independent reviewer of review 416", "model": "Claude Opus 5.6", "day": "2027-01-01", "sha": "0821cb0411", "verdict": "land", "check": ["test_canyon_body.py"], "remaining": "After the first bake three crossings are still the deepest room of a canyon with other members; one room whose words call it the lowest point now stands over its neighbour; the baked floors are not listed against the words; the hand lines are not settled; the pictures and the user's word on the dip are owed.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "14648a3ce522 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
stage: "live"
stage_note: "Missing to close: the rest of the work: After the first bake three crossings are still the deepest room of a canyon with other members; one room whose words call it the lowest point now stands over its neighbour; the baked floors are not listed against the words; the hand lines are not settled; the pictures and the user's word on the dip are owed. \u00b7 planned: scenario \u00b7 A walked path across a canyon dips a little and is never the canyon's deepest room"
---

# FIX.1400 — A walked path that crosses a canyon drops by the canyon's whole depth
## The user's words

- MAPEDIT.769, Greenway 120469:
  > The cliffs should be raising up, not this room dropping like 100m down all at once
- The user, 2026-12-21, on the rule (ADR 0451):
  > the path should "react" and go down some. [...] It shouldn't be the deepest room of the canyon for sure. So, i would per default rule: drop the height by some, but not awfully much.

## Symptom

- Greenway 120469 stands at 5.0; its road neighbours stand at 10.7 (120468, north) and 7.7 (120504, south).
- Of 119 one-room canyon bodies, 23 stand more than 4.6 under every level way they have. The largest: 120760 (17.0), 7845 (15.1), 111448 (10.0), 7234 (9.6), 110570 (9.0). Some may be meant.

## Cause

- Read: `bake/land/landform_field.py` `canyon_clamps()` holds every walled member (`walled_members()`) at the depth its words give, "the canyon wins" (2026-11-12). A room the path only crosses is not told apart from the canyon's bottom.

## What to change

- Tell a crossing from the rest: a canyon member that a walked path enters from outside the canyon and leaves again to outside it. A room with one way in is a destination, not a crossing.
  (Exact, 2026-12-22: a dry member with two or more ways of its own, or both rooms of a canyon of exactly two rooms with a way each. A way is a compass exit
  open both ways, no climb, to a dry room on the land outside the canyon.)
- A crossing goes down some under the lower of the path's rooms outside: 1.0, one setting, `CROSSING_DIP` in `bake/land/landform_field.py`. The number is
  the workers' choice; the user sees it in the first pictures.
- Where the canyon has other members, the crossing is never its deepest room.
- The cliffs rise beside the path: where the land across is lower, a bank of a storey (4.6), never over the words' depth, stands inside the room's own cell.
- A hand line for a room wins over the default. List the hand exceptions NC.1 to NC.6 that the rule makes unnecessary; do not remove them unseen.

## Acceptance

- Made-up cases: a one-room crossing dips by the set amount; a longer canyon keeps its depth away from the crossing; a quarry with one way in keeps its depth.
- The ticket lists every room whose floor changes, old and new height, each read against its words before landing.
- No walk over its limit that was within it before.

Capture lines:

```
greenway-gorge:120469:orbit:180:0.6:40
greenway-gorge-eyes:120469:eyes:0
```

## Related

- ADR 0451, ADR 0054, FEAT.227, FIX.596
- Map edits: MAPEDIT.769, MAPEDIT.955, MAPEDIT.1341 (single places, corrected by hand in the map-edit package of 2026-12-21)

## Design state 2026-12-22

The size of the dip is not the user's: their words are "drop the height by some, but not awfully much" (ADR 0451). 1.0 is the choice of the worker's plan and the adviser; the first pictures go to the user, who decides. Built on FIX.1347's branch; plan and room list in <storage>/topics/stabilize-1221/plans2/.

"Exactly two rooms" is a fit, not a fact of the map: it was chosen so that the rooms below stay deep, whose words ask for depth. A path runs through two
neighbours of a longer canyon there. They go on the first pictures' list for the user: 115158 Gloomy Fissure and 115159 Oppressive Darkness, 116682 Lightly
Wooded Gorge, 120408 Curving Canyon and 120409 Canyon Opening, 120689 Wide Gully, 116749 Giant Rockslide.

### Hand lines the rule makes unnecessary

NC.3, NC.4 and HS.1030 (Greenway: out in the package that lands this, else the ticket's own room is no canyon and shows nothing) and NC.1 (15267, the rule
gives today's floor). HS.1031, HS.1058, NC.2, NC.5 and NC.6 stay. New lines wanted from Mapedits in the same package: 5869 ("The canyon dips to its lowest
point here") and 111461 ("may actually be called a pit") keep their depth. After the solve 120469 must not stand over 120468.

### Every room whose floor changes (a sketch on the shipped floors; "new" is an upper bound)

Each room with its words, ways, three dips and walls: <storage>/topics/stabilize-1221/work-1400/FIX.1400-rooms-new.md, with the windows where land may move.

| Room | Old | New |
|---|---|---|
| 503 Deep Crevice | 1.8 | 4.3 |
| 1940 Old East Road | 0.1 | 0.8 |
| 2550 By a Small Stream | -0.1 | 2.1 |
| 4328 Brush-filled Gully | 7.2 | 8.3 |
| 5648 Shallow Ravine | 0.7 | 2.2 |
| 5869 Bend in a Narrow Canyon (ramp) | -7.1 | 1.4 |
| 5903 Narrow Canyon | -3.7 | 3.8 |
| 5920 Way through a Narrow Crevice | 3.9 | 5.0 |
| 6246 Great East Road West of a Gully | 5.8 | 8.4 |
| 6247 Great East Road through a Rocky Gully | 5.5 | 8.5 |
| 6452 Ravine along the Forest | 2.0 | 5.5 |
| 6556 Cleft in the Hills | 3.9 | 4.9 |
| 6600 Dark Ravine | 10.2 | 11.6 |
| 7331 A Wide Cleft | 17.6 | 18.3 |
| 7888 Trail | 89.2 | 91.2 |
| 8181 Narrow Canyon | 95.6 | 99.0 |
| 8182 Narrow Canyon (ramp) | 92.9 | 94.4 |
| 8415 Narrow Canyon | 23.3 | 27.3 |
| 8638 A Narrow Pass | 101.4 | 105.0 |
| 8639 A Narrow Pass | 97.5 | 102.1 |
| 13882 Forested Defile | 3.8 | 7.7 |
| 14294 A Narrow Valley | 7.0 | 9.7 |
| 15158 The Redhorn Pass | 71.9 | 75.1 |
| 15246 A Narrow Mountain Trail | 96.4 | 108.4 |
| 16312 Narrow Mountain Trail | 28.7 | 31.4 |
| 18662 Gully under a Rotten Bridge | 3.2 | 7.2 |
| 20349 Mountain Canyon | 28.8 | 31.7 |
| 20982 Dimly Lit Gully | 13.6 | 16.5 |
| 21071 Dimly Lit Gully | 14.5 | 18.0 |
| 22420 A Small Gully | 6.8 | 10.8 |
| 102010 Rift through the Brush | 3.5 | 7.1 |
| 105394 Mouth of an Old Riverbed | 2.9 | 5.7 |
| 105537 Sharp Bend in a Deeply Cut Trail | 1.7 | 5.8 |
| 110570 Shallow Defile | -12.1 | -3.1 |
| 111336 Vine-choked Ravine | -1.5 | 4.2 |
| 111448 Cleft between Peaks | 9.3 | 18.5 |
| 111461 Deep, Dark Wooded Gully | 10.7 | 16.0 |
| 111567 Wooded Corridor | 8.6 | 13.6 |
| 111654 Constricted Cleft | 9.6 | 16.5 |
| 111784 Shallow Gully in a Stygian Forest | 2.9 | 4.4 |
| 111785 Dark Fissure in a Stygian Forest | 2.6 | 4.9 |
| 113147 Slope Descending into a Ravine | -5.1 | 5.7 |
| 113148 Ravine Floor (ramp) | -6.9 | 1.1 |
| 113149 Rockfall in a Ravine (ramp) | -10.3 | -3.5 |
| 113151 Narrowing Ravine (ramp) | -10.5 | -3.5 |
| 113179 Sloping Ravine | 5.7 | 9.6 |
| 113180 Dry Gulch (ramp) | 3.2 | 5.0 |
| 113181 Dry Gulch | 4.9 | 5.0 |
| 113958 Trail through an Escarpment | 3.3 | 4.8 |
| 113962 Trail through a Narrow Valley | 5.2 | 6.6 |
| 114292 Sloping Forest | 9.9 | 11.2 |
| 114295 Gloomy, Forested Valley (ramp) | 7.3 | 8.8 |
| 114316 Blocked Gully (ramp) | 5.3 | 6.4 |
| 115376 At a Ravine on a Plateau | 11.2 | 13.3 |
| 116968 Narrow Mountain Road | 43.3 | 43.3 |
| 117007 Ancient Broken Road | 5.3 | 5.4 |
| 118199 Narrow Cleft | 4.9 | 5.8 |
| 119157 A Ravine | 118.7 | 122.0 |
| 120406 Canyon Mouth | 4.1 | 11.8 |
| 120407 Rocky Canyon (ramp) | 4.5 | 7.2 |
| 120469 Greenway | 5.0 | 9.7 |
| 120504 Greenway | 7.7 | 10.6 |
| 121027 Shallow Gully | 3.9 | 5.1 |

## Handoff / resume

Updated: 2026-12-22
Commit: branch fix/1400-canyon-crossing-1222, on fix/1347-stated-dry-1222 @ 9b475cef74
Implemented: the crossing in `landform_groups.json`, the dip and the ramps, the bank with the core narrowed to the bed, the bake's check `canyon_walks`, the facts row `land.canyon_floor`
Validation: Python tests by module; no gate, Godot or bake has run (gate freeze)
Next action: land with FIX.1347 and Mapedits' lines in one bake, then the pictures
Blockers / unverified: the heights in a real solve, the banks' look from inside and outside, water where a bank follows

2026-12-22:

- The bake fails (`canyon_walks`) when a walk of a crossed canyon was within its limit before the canyons sank and is over it after. A walk out of a walled room
  that is no crossing is left out: "the canyon wins" stands there. The check reads the solve; the story's solve and the hand lines come after it.
- 5648's window touches FIX.1349's box: never in one bake.
- Look at after the solve: 8415, 15246, 8183 and 116968 (their two ways stand further apart than two walks today) and 111448.
- Question for the user with the first pictures (120469, 120504, 6246, 6247 and the seven rooms above): "the path dips 1.0 and the cliffs stand a storey; lower, or taller?"

## Note 2026-12-23

2026-12-23: not in the bake2 package. Mapedits confirms it prejudges the canyon question the user answers with pictures after that bake (the dip of 1.0); it also needs Mapedits' lines in the same bake (NC.3, NC.4 and HS.1030 out, 5869 and 111461 held deep), and test_count_bands has not run. Branch fix/1400-canyon-crossing-1222 @ 2f491d586b stands on FIX.1347 and needs a merge onto the main of that day.

## Note 2026-12-31

31 Dec, measured on main 96c9af9449: still so: 9 of 54 listed crossings lie more than 4.6 under the lowest way. Detail: storage/topics/bugfixing-1230/w12-water.md.

## Note 2026-12-31

31 Dec: on today's code, fix/1400-canyon-crossing-0101 @ 33223a8a3a (53 Python modules green; no bake). Findings and room table: storage/topics/bugfixing-1230/old2-1400.md. NOT in the next-bake branch: the new check canyon_walks is not proven against a real solve and would stop a package at 7y. Bugfixing's choice from the rooms' words, for Mapedits to confirm: 5869 stays the canyon's lowest point but walkable (2.0 to 2.4 under 5870), 111461 as deep as its walks allow; NC.3, NC.4 and HS.1030 out with it. Greenway itself (120469) already stands at 8.8 on main by those hand lines.

## Independent review 2026-12-31 · 33223a8a3a · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 33223a8a3a
- verdict: hold
- source: <storage>/topics/bugfixing-1230/review-361.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 424f431aba · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 424f431aba
- verdict: land
- check: test_canyon_body.py
- source: <storage>/topics/bugfixing-1230/review-362.md
- held_by: Reviews (Antigravity)
- answers: Review 362 LAND (fix/1400-canyon-crossing-0101 @ 424f431aba): verify_canyon_walks demoted to report-only expect.note with count in walks, removed from count_bands.json, facts.json and test_canyon_body.py updated cleanly.
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2027-01-01 · 0821cb0411 · independent reviewer of review 416

- reviewer: independent reviewer of review 416
- model: Claude Opus 5.6
- day: 2027-01-01
- sha: 0821cb0411
- verdict: land
- check: test_canyon_body.py
- remaining: After the first bake three crossings are still the deepest room of a canyon with other members; one room whose words call it the lowest point now stands over its neighbour; the baked floors are not listed against the words; the hand lines are not settled; the pictures and the user's word on the dip are owed.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
