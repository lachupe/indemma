---
id: "FIX.2554"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-water"
verification: {"visual": "the planks at 110637 lie over the water"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/waterfront_smoke.gd"
deep_check: "one view of 110637"
review: {"reviewer": "water-nobake-reviewer", "model": "claude-opus-5-6", "day": "2027-01-02", "sha": "7122af11ca", "verdict": "land", "check": ["waterfront_smoke"], "source": "independent subagent aac00df5b166413c5, read-only, 2027-01-02", "topic": {}, "recorded_by": "unregistered"}
implementers: ["bugs-water"]
stage: "handed-over"
branch: "fix/water-nobake2-0102@7122af11ca"
worktree: "mume3d-bugs-water-0102"
stage_note: "No bake. Review LAND on 7122af11ca. Landing gate ran on 4043abe6fe, the same files (git diff empty): 28 Python modules and 8 of 9 smokes pass, red only in old_kit_smoke (room 101801, known: MAPEDIT.1857, red in other branches too). handover_check refuses for the missing gate record of 7122af11ca alone; arch is held for bake0102 since 13:05."
assignment: {"session": "bugs-water", "name": "bugs-water", "machine": "archalpha", "worktree": "mume3d-bugs-water-0102", "branch": "fix/water-nobake2-0102@7122af11ca", "started": "2027-01-02T12:15:10Z"}
---

# FIX.2554 — The Broad Pier's planks lie under the water
## Goal and scope

Outcome: the planks of a wharf that stands over water lie on its deck, over the water, and are walked on there.
Fact and owner: the drawn floor of a room, src/runtime/ground/drawn_ground.gd

## Request and cause 2027-01-02

Capture rooms: 110637, 110561

Request: FIX.2533, "110561: square patches of other water, toy-sized houses on the shore".
Cause: the striped patch is the plank floor of 110637 Broad Pier. The water step gives this wharf a deck at 0.5 over water at 0 (water.json `decks`). The client laid its planks at DrawnGround.in_room(), which for a room on the land reads the land at the room's middle. For a wharf over water that land is the bed, so the planks and everybody on them stood on the bottom. 110637 is the only wharf of today's map that stands over water; the other twelve stand on land.
The small houses are the houses of a miniature village, and are as intended.

## Acceptance

- At 110637 the planks are over the water, and a player stands on them.

## Validation

tests/waterfront_smoke.gd: every wharf with a water deck has its planks over its water and is walked there. One view of 110637.

## Independent review 2027-01-02 · 7122af11ca · water-nobake-reviewer

- reviewer: water-nobake-reviewer
- model: claude-opus-5-6
- day: 2027-01-02
- sha: 7122af11ca
- verdict: land
- check: waterfront_smoke
- source: independent subagent aac00df5b166413c5, read-only, 2027-01-02
- recorded_by: unregistered
