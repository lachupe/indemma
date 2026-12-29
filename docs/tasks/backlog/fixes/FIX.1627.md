---
id: "FIX.1627"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "117660 shows four wide windows"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Look at 117660 after the bake"
landed: "2aeb2886a570 2026-12-28"
landed_work: "b82f689a8921"
track: "House kit track"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "House kit worker", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
review: {"reviewer": "closing-reviewer-1229", "day": "2026-12-29", "sha": "b82f689a8921", "verdict": "land", "check": ["test_bree_crowns.py"], "source": "storage/topics/house-kit-tickets-1229/closing-review.md", "landed": "2aeb2886a570 2026-12-28", "topic": {}, "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"}
closed: "2026-12-29"
---

# FIX.1627 — Dainty Home 117660 tells of four wide windows, the house kit draws two gable windows
## Goal and scope

Request: Found 2026-12-24 by Graphics (FEAT.749 study): 117660's words say "curtains on four wide windows"; its crown in data/house_kit/bree_crowns.json holds two gable windows.
Outcome: Dainty Home 117660 shows the four wide windows its words tell of. Not checked yet whether the ground-floor wall bays (side_kit_draw.gd glazed_field()) draw windows there.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Seen from outside after the bake, 117660 shows four wide windows (bays and gable together), or the ticket records why two.

## Validation

A look at 117660 after the bake; tests: not named, not decided.

Capture rooms: 117660

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Found 2026-12-24

Told by Graphics (FEAT.749 study). 117660's words: "curtains on four wide windows". Its crown in data/house_kit/bree_crowns.json holds two gable windows. Not checked yet: whether the ground-floor wall bays (side_kit_draw.gd glazed_field()) draw windows there; look after the bake. House kit's.

## Note 2026-12-28

Built 5425322803 on fix/1627-dainty-home-1228: four wide ground-floor windows (two north, one east, one west), none in the roof; south is held by the neighbour. Roof: the kit has no fall to both south and west, so the nearest form, one slope high north falling south; shingle, since thatch cannot lie on one slope. Notes: storage/topics/fix-1627/build.md. Not seen in game.

## Note 2026-12-28

Pictures of 2aeb2886a5 (storage/topics/fix-1627/shots/): windows east, west and north-west drawn; the planned second north window (x +4) is missing in the game, back to the builder. The roof is not judged yet: the views stood inside the room.

## Note 2026-12-28

North window moved from x=+4 to x=+9 (a918d687ef): x=+4 sat on the seam between two baked wall edges (117088 / 117078 stretches), so neither drew its glass. Cause and views: storage/topics/fix-1627/build.md.

## Note 2026-12-28

Pictures looked at 2026-12-28 (taken at 8651b6c5fe): mono roof high on the north; both north windows with glass and shutters (117088 and 117078, eyes south). storage/topics/fix-1627/shots/v2. Branch fix/1627-dainty-home-1228 @ 4744c7d08a is merged with main a3dc2e22ee, test_bree_crowns, test_bree_small and test_model_stand_ins green there. Open: landing gate, waiting for the rented machine to get nb5's packs; then hand over.

## Note 2026-12-28

Landing gate PASSED at 4744c7d08a, handed to the coordinator 2026-12-28 (no bake).

## Independent review 2026-12-29 · b82f689a8921 · closing-reviewer-1229

- reviewer: closing-reviewer-1229
- day: 2026-12-29
- sha: b82f689a8921
- verdict: land
- check: test_bree_crowns.py
- source: storage/topics/house-kit-tickets-1229/closing-review.md
- recorded_by: bc410bdf-7d74-5f6b-bc84-caa0fd7f992c
