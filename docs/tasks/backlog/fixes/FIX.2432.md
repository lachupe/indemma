---
id: "FIX.2432"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["c8576cd6ee628511d9ca982bcfdecbfb"]
verification: {"scenario": "In 9321 the shut way down shows a door"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
landed: "b82134a8ccd1 2026-12-31"
landed_work: "2e3b7bc50798"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "2e3b7bc507", "verdict": "land", "check": ["shell_lid_smoke"], "source": "<storage>/topics/bugfixing-1230/review-340.md", "landed": "b82134a8ccd1 2026-12-31", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
visual_proof: {"landed": "b82134a8ccd1 2026-12-31", "scope": "b60a5bc4d9e5c25e62255d60860476bca9a7eb4b37228ed6b05a0ea80b1f13d0", "cameras": [], "pictures": ["<keep>/finds/after-pictures/FIX.2432/3e96a02a6fbd405af19b5b285b6d10951b5469089000661db79dbfaa5b15042c-2026-12-31-own-camera.png", "<keep>/finds/after-pictures/FIX.2432/4a8b9302aa75310210457f83a8ca71739cc10e1fd9fb59dd65ce8bad381d2c8c-2026-12-31-landed-main-sheet.jpg"], "condition": null, "head": "cf91cbf3ad17567dfcf8eee134f8f8fe5f6df548", "reason": "yes: room 9321, a shut wooden plank trapdoor with iron straps and ring covers the way down (own-camera, and tile 1 of landed-main-sheet); a small dark sliver shows at its upper-left edge"}
stage: "shots"
stage_note: "Missing to close: the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 In 9321 the shut way down shows a door"
---

# FIX.2432 — Goblin-town, the Great Hall: the way down has a door in the game but is drawn as an open hole
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> exit down has a door

Room 9321 (The Great Hall), request c8576cd6ee628511d9ca982bcfdecbfb, picture `<keep>/finds/request-pictures/c8576cd6ee628511d9ca982bcfdecbfb.webp`, camera `{"fov_degrees": 40, "heading_degrees": 319.7, "looking_down_degrees": 73.8, "position": [6755.48, 28.3, 916.05]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- Shut, the way down of 9321 shows a door or lid; open, it shows the hole.
- Count every way down with a door that is drawn without one; none left.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture shows an open dark hole under a rock beside the player; the exit list says `[down]`, a shut door. Reading of the words: the door is missing from the drawing.
- Map seed: 9321 down to 100526 is a door, not hidden. Related: FIX.1894 (a way drawn by a model without a leaf looks open when it is shut, done), FEAT.272 (ways up and down drawn from the room's words).

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Independent review 2026-12-31 · cbf9fa7e7813 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: cbf9fa7e7813
- verdict: land
- check: shell_lid_smoke
- source: <storage>/topics/bugfixing-1230/review-322.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 145464c75a · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 145464c75a
- verdict: land
- check: shell_lid_smoke
- source: <storage>/topics/bugfixing-1230/review-327.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 2e3b7bc507 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 2e3b7bc507
- verdict: land
- check: shell_lid_smoke
- source: <storage>/topics/bugfixing-1230/review-340.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2026-12-31

31 Dec: picture of main 2081f0838b from the ticket's own camera, looked at by Bugfixing: storage/topics/bugfixing-1230/landed-look.jpg (2432 shut lid over the way down; 2433 one pair of halves, no dark doorway before it; 2435 boulder shut in its opening, its sideways slide is not in a still).

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.2432/3e96a02a6fbd405af19b5b285b6d10951b5469089000661db79dbfaa5b15042c-2026-12-31-own-camera.png
- <keep>/finds/after-pictures/FIX.2432/4a8b9302aa75310210457f83a8ca71739cc10e1fd9fb59dd65ce8bad381d2c8c-2026-12-31-landed-main-sheet.jpg
