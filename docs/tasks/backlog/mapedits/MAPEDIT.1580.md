---
id: "MAPEDIT.1580"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Picture of 104381 looking east after the bake"}
topic_plan: "self"
fast_check: "focused test of the changed rule"
deep_check: "fresh review and picture"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
landed: "097acd55deb6 2026-12-29"
landed_work: "0443c7f06cf0"
review: {"reviewer": "independent Sonnet review 1580 and 1159", "model": "claude-sonnet-5-5", "day": "2026-12-28", "sha": "097acd55deb6", "verdict": "land", "check": ["waterfalls_smoke"], "remaining": "pictures after the bake: 104381 east, 100528 west, 3852 unchanged", "source": "<storage>/mapedits-1227/ten/review-1580.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80", "landed": "097acd55deb6 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1580 — The river leaves the rocky passage 100528 as a waterfall down to 104381

Split from MAPEDIT.1565 (the river passage 100528), where the user said on 2026-12-28: "It goes from south to the west. And the
passage should be bigger it think. The whole river flows through it".

104381's own words: the river "gushes out of a hole halfway up the eastern rockwall". Today nothing is drawn there: the passage ends in
an 8 wide opening in its west wall, and 104381 has neither the hole in its east wall nor falling water.

## Acceptance

- In 104381 a hole stands about halfway up the east rock wall, and the river falls from it into the water below.
- In 100528 the water runs out through the west opening.

## Where to start

The hand fact `waterfall` of a room (src/runtime/world/ Waterfalls; the mouth word `fall_opening`) is a way in behind falling water, not
water leaving a hole: whether it can carry this is not checked.

## Validation

Capture rooms: 104381, 100528
Look east from 104381 and at the west side of 100528, both after a bake.

## Independent review 2026-12-28 · 0b1492232ae3 · independent Sonnet review 1580

- reviewer: independent Sonnet review 1580
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: 0b1492232ae3
- verdict: land
- check: waterfalls_smoke
- remaining: pictures after the bake: 104381 east, 100528 west, 3852 unchanged
- source: <storage>/mapedits-1227/ten/review-1580.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Independent review 2026-12-28 · 097acd55deb6 · independent Sonnet review 1580 and 1159

- reviewer: independent Sonnet review 1580 and 1159
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: 097acd55deb6
- verdict: land
- check: waterfalls_smoke
- remaining: pictures after the bake: 104381 east, 100528 west, 3852 unchanged
- source: <storage>/mapedits-1227/ten/review-1580.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Note 2026-12-29

Missed the night bake nb10 (2026-12-28): the hand-over went to the session Bake instead of the coordinator. Goes in the 13:00 bake of 2026-12-29: after nb10 lands, merge main and send PLEASE LAND to the coordinator. Not baked or pictured yet.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
