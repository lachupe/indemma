---
id: "FIX.979"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "10991 east: a wall unfound, the plank door found, from inside and from 10995"}
topic_plan: "self"
fast_check: "hidden_house_side_smoke"
deep_check: "landing gate; pictures where a room is named"
landed: "3326ff937fae 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "1d3cf08ac788", "verdict": "land", "check": ["way_object_rows_smoke"], "remaining": "pictures of 10991 and 10995; the shut door painted outside against the houses decision of 2026-11-23", "source": "storage/topics/bugfixing-1224b/review-independent-979.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "3326ff937fae 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.979 — 10991 A Dirty Cabin: the secret exit east to 10995 A Small Footpath shows an open gap with sky in both states
## Goal and scope

The coordinator's picture check of secret doors, 2026-12-07 (words as filed): "10991 A Dirty Cabin, secret exit east to 10995 A Small Footpath (plank leaf): from inside, the east side is an open gap with sky beyond in BOTH states (found and unfound), no leaf and no plug; unfound, a fireplace prop stands in the gap. From outside (10995 looking west) the cabin shows a closed door in both states. Expected: unfound = wall, found = the door, from both sides."

Not judged further: the verifier looks at the whole room, both states, from inside and from 10995.

## Acceptance

- Unfound: the east side of 10991 is a wall from inside and outside, no fireplace prop in the gap.
- Found: the east side is the door (the plank leaf) from both sides.

## Request picture

<keep>/finds/request-pictures/FIX.979.webp (the capture sheet of 10991, found and unfound; kept for the verifier and the user)

## Validation

Capture 10991 and 10995 in both states (FIX.980's set-up), judge the whole room.

## Handoff / resume

Updated: 2026-12-17
Next action: after the next bake (it carries FIX.1199), capture 10991 and 10995 found and unfound with FIX.980's set-up
Blockers / unverified: the next bake; the drawn result; the found state's sky from inside is not explained by reading

## Old bugs check 2026-12-17

Map: 10991 A Dirty Cabin (indoors) has exit east to 10995 A Small Footpath, hidden and a door; 10995's exit west is
hidden too. The way row 10991:east|10995:west in the bake this check read is drawn by the house model, with the kit
gate frame and a plank leaf on face a. Face a (10991) had wall "kit" and an old-style cover `of: "wall"` with no kit,
which draws nothing (the open gap from inside in both states); face b (10995) had wall "none" and the leaf as its
cover, so the closed door shows from outside in both states. That matches the report.

FIX.1199 (landed 2026-12-17, 749fa49ab8) moved the cover's choice into bake/side_pieces/side_pieces.py and says the old
`of: "wall"` covers draw nothing until the next bake; under it a model-held wall takes the leaf cover a secret's way
draws. Whether that gives "unfound = a wall, found = the door" from both sides, or the leaf in both states, is the
open design question of FIX.1211 (a doorway with a cut cover, or the plain wall until found); it is not decided here.

The fireplace: unfound, KnownExits.closure_on treats the unknown secret side as a wall, so the hearth prop ("uncleaned
fireplace; wall") may stand on the east side. Once that side draws a wall it is a fireplace on a wall, not in a gap.

Pictures that judge it, after the next bake: 10991 from inside facing east, and 10995 facing west, each with
`Capture set-up: #discovery found` and `#discovery unfound` (FIX.980).

Capture set-up: #discovery found
Capture set-up: #discovery unfound
Capture rooms: 10991, 10995

## Current work 2026-12-15

The earlier entry filed the open gap for investigation. Compare 10991 and 10995 with the secret found and unfound before choosing a repair.

## Audit 2026-12-20

Returned from `needs-verification` to `open`: open gap for investigation; no fix commit yet.

## Pictures of main 220527f020, 2026-12-25

r10991-east.png and r10995-west.png in storage/rented/results/tmp-shots-bugfix-main-1224-1224-235450-3940171/pics, doors shut, discovery state not set. From inside the secret side is not an open gap: a plain flat red-brown panel fills the doorway, with two slivers of daylight at its foot. From outside the house model's door shows closed. Still wanted: found and unfound pictures; whether an unfound secret shows a wall or a door is FIX.1211's open question.

## Independent review 2026-12-25 · 1d3cf08ac788 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 1d3cf08ac788
- verdict: land
- check: way_object_rows_smoke
- remaining: pictures of 10991 and 10995; the shut door painted outside against the houses decision of 2026-11-23
- source: storage/topics/bugfixing-1224b/review-independent-979.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
