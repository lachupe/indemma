---
id: "FIX.1754"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Underground hall closed sides show own wall or rock with zero orange earth through walls"}
topic_plan: "self"
fast_check: "whole-map count test of unbacked underground hall sides"
deep_check: "eye-level pictures of 116587, 96979, 38534, 5425, 37597"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1754"]
landed: "f236545866e1 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "1505776fbba3", "verdict": "land", "check": ["face_rows_smoke"], "remaining": "116587 west and 96979 east after the 7s bake; 14 rests() sides.", "source": "storage/topics/bugfixing-1224b/review-independent-33.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1754 — Orange earth shows in patches through closed walls of underground halls beside a higher neighbour
## Goal and scope

Request: found while working on FIX.1725 (Bugfixing session, 2026-12-25).
Outcome: a closed side of an underground hall shows its own wall or rock from the floor up; the land behind it is never seen inside.

## Acceptance

- 116587 west, 96979 east, 38534 west, 5425 east and 37597 south show no earth from inside.
- The whole-map count of such stretches with no wall piece at the floor and the land in view is 0, or each one left is named with its reason.

## Validation

A fast test of the count (built rooms underground, outside the cave shell, a neighbour's floor more than 0.5 higher); pictures of the five rooms from the eyes.

## Decisions and evidence

The surround's land (FrameLand) stands on the side's plane. 131 stretches of that kind, 53 in 42 rooms have no kit wall piece at the floor. At 116587 west the pieces of `96672:east|116587:west` cover the southern 16 units from -4.6; over the northern 8 only `rest:west/116587#0` stands, from -0.35 up (bake/side_pieces/side_frames.py rests()). In the jagged cases the flat land face and the room's uneven dark face seem to cross (inferred from the look; the surround was hidden only at 116587).
Two possible cures, neither tried: the bake lays the missing wall, or the land stays behind a closed side.
Pictures: storage/rented/results/fix-1725-earth-in-doorways-1225-1225-224900-1215784/pics (a 96979, b 38534, c 37597, d 5425), ...-220843-761129/pics (w, wn: 116587).
Source: storage/topics/bugfixing-1224b/1725-findings.md, "Second look".

## Independent review 2026-12-26 · da8c881b77c5 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: da8c881b77c5
- verdict: land
- check: test_side_frames.py, held_floor_land_smoke
- remaining: A and B land together; after the bake pictures of the five sides; what draws the orange panel at 116587 west is unknown
- source: storage/topics/bugfixing-1224b/review-independent-1754.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Seen in the new world

2026-12-26, world of nb1226 (main b067bc51a2), pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-161929-4133904/pics/d*.png. NOT cured at three of the five sides. 96979 east: no masonry at all, one bare smooth brown face over the lava, orange strips at the top edge. 38534 west: the masonry course now stands, but flat brown patches come through it (a star shape left of the middle, points at the floor, shapes over the cornice) and a tall brown slab fills the left corner. 116587 west: masonry stands, but a dark brown panel stands beside the stair and an orange strip shows at the right edge. 5425 east and 37597 south look right. Open: why 96979 east got no lower course although the bake half (91e8a7c83b) is in this world; what draws the patches at 38534 and the panel at 116587.

## Independent review 2026-12-26 · 1505776fbba3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 1505776fbba3
- verdict: land
- check: face_rows_smoke
- remaining: 116587 west and 96979 east after the 7s bake; 14 rests() sides.
- source: storage/topics/bugfixing-1224b/review-independent-33.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
