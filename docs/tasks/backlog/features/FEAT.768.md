---
id: "FEAT.768"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"
worker_size: "medium"
requests: ["FEAT.757"]
verification: {"scenario": "census before and after over the baked world: nobody off the floor in the 461 rooms, scenery unchanged"}
topic_plan: "docs/plan/combat-track.md"
fast_check: "crowd_smoke"
deep_check: "bridge_deck_crowd_smoke, fight_wells_smoke"
review: {"reviewer": "a53e71356b3024e61", "day": "2026-12-27", "sha": "65116e9476f5", "verdict": "land", "check": ["bridge_deck_crowd_smoke", "crowd_smoke"], "source": "storage/topics/crowd-review-1224/review-768-cure.md", "topic": {}, "recorded_by": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"}
implementers: ["ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"]
stage: "baking"
branch: "fix/768-floor-on-the-view-1227"
worktree: "mume3d-combat768"
stage_note: "package nr0600"
assignment: {"session": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "name": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "machine": "archalpha", "worktree": "mume3d-combat768", "branch": "fix/768-floor-on-the-view-1227", "started": "2026-12-27T05:50:14Z"}
---

# FEAT.768 — Every outdoor land room gets a measured floor for people
## Goal and scope

Request (the user, 2026-12-26): "Do we have playable area placement in the room? Is it smart enough?" Asked then "shall I build them for all outdoor land rooms? I recommend it. It needs one bake.": "Yes, please". First raised by FEAT.757.
Outcome: the bake measures, for each outdoor land room, the ground people can stand on: near the room's floor in height and reached on foot from the stand point. The crowd, a fight, the theory mobs and the player's own place use it instead of the 4.0 circle and the strips. Small indoor rooms are checked in the same work: today an indoor room takes nine tenths of a full cell whatever its real size.
Depends on: none.
Constraints: the look of the land does not change. ActiveArea also decides where props, trees and cover stand, so the floor for people is a separate record and never moves or removes scenery (decided by session Combat, 2026-12-26). FigureFloor.allows() stays the one floor rule (figure.spot). Caves, hand zones and bridge decks keep theirs. Every exit stays reachable. One bake, made by the coordinator.

Fact and owner: figure.spot, src/runtime/world/figure_floor.gd:allows; new: the measured floor, written by the bake

## Acceptance

- On the rooms of the census (461 with ground more than 1.5 off the room's floor inside the circle, of 18,539 outdoor land rooms) nobody stands off a ledge or on a bank.
- A flat open room offers at least the floor it offers today.
- The floor reaches every exit people can walk to, and the stand point lies on it.
- Props, trees and cover stand exactly where they stood.
- A room without a record behaves as today.

## Validation

A Python test of the measuring on made-up ground (flat, ramp, ledge, islands, an exit up a bank), the census before and after over the baked world, crowd_smoke, fight_wells_smoke and bridge_deck_crowd_smoke, one picture run of a few of the worst rooms after the bake.

## Decisions and evidence

- Measured 2026-12-24, height_fine.bin against heights.json, inside the 4.0 circle: 4,775 rooms have ground more than 0.5 off the floor, 1,082 more than 1.0, 461 more than 1.5, 175 more than 3.0 (storage/topics/crowd-review-1224/feat-757.md part F).
- 2026-12-26: the zone of play_zones.json is not used for this, because a zone also clears scenery and drops the strips to the exits.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Part 1, 2026-12-26

Measuring built at e8e1ce5f5f (bake/people_floor.py, tests/test_people_floor.py, census): 18,468 of 18,496 outdoor land rooms get a floor, 28 keep the circle. Limits: height 1.5, slope 0.75, step 0.5, strips 1.0 to each side. Decided by session Combat: bystanders fill today's middle first and use the rest only when they do not fit; a fight may use the whole floor; deep water is no floor; margin on closed sides 1.0, at most an eighth of the room; small indoor rooms by their laid size, for people only.

## Independent review 2026-12-26 · 4cb83ec156ad · a305e60c748d99d83

- reviewer: a305e60c748d99d83
- day: 2026-12-26
- sha: 4cb83ec156ad
- verdict: land
- check: test_people_floor.py, crowd_smoke
- remaining: bake with the new step 8p; after it the count against 18,468/28, the census and pictures of the worst rooms
- source: storage/topics/crowd-review-1224/review-768.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c

## Note 2026-12-27

12-27: landed afe17b05de, but the game never used the record: PeopleFloor asked the built view for the map, which end_build() drops. Cure on fix/768-floor-on-the-view-1227 @ 65116e9476, game only, no bake; checked on six real rooms (bridge_deck_crowd_smoke survey_floor) and by pictures.

## Independent review 2026-12-27 · 65116e9476f5 · a53e71356b3024e61

- reviewer: a53e71356b3024e61
- day: 2026-12-27
- sha: 65116e9476f5
- verdict: land
- check: bridge_deck_crowd_smoke, crowd_smoke
- source: storage/topics/crowd-review-1224/review-768-cure.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c

## Note 2026-12-27

Exceptions, 12-27: 6964 (measured floor only 2.5) and 16294 (road point 0.18 outside its floor) keep the old circle; in 6964 some people still stand on or against the rock.
