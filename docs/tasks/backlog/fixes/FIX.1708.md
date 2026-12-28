---
id: "FIX.1708"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"visual": "9204: every cobweb hangs from a wall, a ceiling or a tree, none in the open"}
topic_plan: "self"
fast_check: "cocoon smoke"
deep_check: "landing gate and the look or count named in the verification"
landed: "38d1e2703fd0 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "dd6f0acbceb0", "verdict": "land", "check": ["cobweb_holds_smoke", "rock_held_cut_smoke"], "remaining": "merged tree with FIX.1764 green; landing; bake", "source": "storage/topics/bugfixing-1224b/review-independent-1708.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "38d1e2703fd0 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1708 — Cobwebs hang in the open in the middle of a room, with nothing to hang from (An Ancient Cellar 9204)

## Goal and scope

Request, the user, 2026-12-25, with a picture of An Ancient Cellar 9204: "This things can't just hand out there in the open".
Picture: `<storage>/topics/bugfixing-1224b/cobwebs-9204-user.webp`: about eight web sheets spread over the open floor of the cellar, their tops at shoulder height, touching no wall, beam or ceiling; one stands right in front of the camera.
The room's words: "the ceiling beams are covered with spider webs".
Outcome: a web always hangs from something that is drawn: across a corner of two walls, along a wall under the ceiling, from the ceiling or its beams, or between trees outdoors. A web with nothing to hold it is not drawn.
Constraints: a rule for every room, not for 9204; spider comfort (ladybirds and vines instead of webs) keeps working and keeps the same places.
Fact and owner: the prop rule `cobweb` in data/props/rules.json and the place of a corner prop; the height in ObjectView.build_cobweb.

## Known from reading

- ObjectView.build_cobweb (src/runtime/bodies/object_view.gd) hangs every web with its top at a fixed 2.6 (COBWEB_TOP), whatever the room's height.
- data/props/rules.json `cobweb`: place `corner`, max 2, scatter_max 8. The model br1219_cobweb_sheet_thick is made "to hang across a corner".

## Acceptance

- 9204: no web stands free in the room; webs hang at the ceiling's beams and in the corners.
- No web on the map hangs without a wall, ceiling, beam or tree at its upper edge; the webs moved and dropped are counted.

## Validation

A rule test on made-up rooms, red without the fix. Pictures of 9204 and of one spider room in Mirkwood.
Capture rooms: 9204

## Independent review 2026-12-25 · 6d47ac156c58 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 6d47ac156c58
- verdict: hold
- check: cobweb_holds_smoke
- remaining: the smoke cannot pass as written; cave corner webs untested
- source: storage/topics/bugfixing-1224b/review-independent-1708.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Look 2026-12-25 evening (Bugfixing)

Pictures of 43eeaf4596 opened by the main session (storage/rented/results/tmp-1708b-pics-1225-202605-134256/pics): webs in 9281, 118692, 120111, 115717 and 9204 lie on rock or in a corner, none in the open. Left: the cocoons in 112319 stand by the wall, but their strings end in the air. The round dark patches on the floor of 9204 are the drawn puddles, not webs (by data and code, not proven by a picture).

## Independent review 2026-12-25 · 43eeaf459678 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 43eeaf459678
- verdict: hold
- check: cobweb_holds_smoke
- remaining: other counted props keep main's places; no wait on the main thread at a rebuild; reasons for the 21 rooms without webs
- source: storage/topics/bugfixing-1224b/review-independent-1708b.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 10007a8bd531 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 10007a8bd531
- verdict: hold
- check: cobweb_holds_smoke
- remaining: webs on the rock of hidden ways; webs left in the air where the near wall is cut away for the camera
- source: storage/topics/bugfixing-1224b/review-independent-1708c.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · fb5c17742413 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: fb5c17742413
- verdict: land
- check: cobweb_holds_smoke
- remaining: Webs at a wall cut away for the camera are on their own branch fix/1708c-cut-with-the-rock-1226; the smaller web for 19 rooms is FIX.1755. Needs the bake.
- source: storage/topics/bugfixing-1224b/review-independent-1708c.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · e4371a9f3c2e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: e4371a9f3c2e
- verdict: hold
- check: cobweb_holds_smoke, rock_held_cut_smoke
- remaining: saved material and shader_inputs row of stand_in_held; merge with joint-1225i; green together with FIX.1764
- source: storage/topics/bugfixing-1224b/review-independent-1708.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · dd6f0acbceb0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: dd6f0acbceb0
- verdict: land
- check: cobweb_holds_smoke, rock_held_cut_smoke
- remaining: merged tree with FIX.1764 green; landing; bake
- source: storage/topics/bugfixing-1224b/review-independent-1708.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
