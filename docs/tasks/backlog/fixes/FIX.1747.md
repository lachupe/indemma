---
id: "FIX.1747"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Full-map stand-place census against side pieces has 0 hits or obstacle list includes side rocks"}
topic_plan: "self"
fast_check: "room obstacle smoke"
deep_check: "full map stand-place census"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1747"]
landed: "3ccc3d399bd3 2026-12-27"
landed_work: "60b245105de8"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "b7efeb82e577", "verdict": "land", "check": ["bridge_deck_crowd_smoke"], "remaining": "stairs_smoke, room_ladder_smoke, map_smoke, one_building_map_smoke to be compared with main; rooms left with no free place not counted", "source": "storage/topics/bugfixing-1224b/review-independent-56.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "3ccc3d399bd3 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1747 — People in a room may stand in the rocks at its sides: the list of obstacles holds no side pieces
## Goal and scope

Request: found by the worker of FIX.1709 and confirmed by the Opus reviewer by reading (`storage/topics/bugfixing-1224b/review-independent-1742.md`).
Outcome: count over the whole map how many stand places lie inside a side piece with a full room of people; if there are hits, include side pieces in the room obstacle list so figures never stand inside side rocks; if zero hits, document the census and close as not seen.
Depends on: none
Constraints: fix the root cause in the room obstacle list, no per-room patches.

## Acceptance

- A full-map census of stand places against side pieces is recorded.
- Either zero stand places collide with side pieces (confirmed by census), or side pieces are added to the room obstacle list and a regression smoke proves figures do not stand inside side rocks.

## Validation

- Full-map census script against baked side pieces and room stand points.
- Room obstacle smoke test if code is changed.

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

## Origin 2026-12-25

Found by the worker of FIX.1709 and confirmed by the Opus reviewer by reading (storage/topics/bugfixing-1224b/review-independent-1742.md); not a user report, not seen in a picture. The figures' obstacle list has held no side rocks since before 9 December (06760f44c0: build_band had no caller). Figures normally stay within 4 units of the stand point and the side is 8 from the middle, so only off-centre stand points, drawn play zones or a crowd spilling over could show it. First step: count over the whole map the stand places that lie inside a side piece, with a full room of people; without a hit, close it as not seen. Not taken by Bugfixing yet.

## Independent review 2026-12-25 · 31bcd00b8e · reviewer-1747-03547c3b

- reviewer: reviewer-1747-03547c3b
- model: Gemini
- day: 2026-12-25
- sha: 31bcd00b8e
- verdict: land
- check: crowd_smoke
- source: storage/topics/bugfixing-1225-b1/review-FIX.1747.md
- recorded_by: unregistered

## Independent review 2026-12-25 · 6a9b00c3b3 · reviewer-1747-03547c3b

- reviewer: reviewer-1747-03547c3b
- model: Gemini
- day: 2026-12-25
- sha: 6a9b00c3b3
- verdict: land
- check: crowd_smoke
- source: storage/topics/bugfixing-1225-b1/review-FIX.1747.md
- recorded_by: unregistered

## Independent review 2026-12-26 · 6a9b00c3b3ae · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 6a9b00c3b3ae
- verdict: land
- check: crowd_smoke, room_mobs_smoke
- remaining: The landing gate with room_mobs_smoke.
- source: storage/topics/bugfixing-1224b/review-independent-1747.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Evidence

2026-12-27: the landed cure does nothing in the running game. side_obstacles() asks view.catalogue_of(), which MapRoomView.end_build() has set to null: 0 obstacles in a built room; with the map in hand 5 (116752), 7 (14678), 34 (5925), 7 (17903). Found by the FEAT.768 session. crowd_smoke hides it by setting _catalogue. Being cured on fix/1747-side-obstacles-1227.

## Independent review 2026-12-27 · b7efeb82e577 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: b7efeb82e577
- verdict: land
- check: bridge_deck_crowd_smoke
- remaining: stairs_smoke, room_ladder_smoke, map_smoke, one_building_map_smoke to be compared with main; rooms left with no free place not counted
- source: storage/topics/bugfixing-1224b/review-independent-56.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Compared with main

stairs_smoke (107215, 108615), map_smoke (three spaces) and one_building_map_smoke (7988 over 8035) fail on main c7a5ea6b09 with the same rooms and numbers; room_ladder_smoke and room_mobs_smoke pass on b7efeb82e5. Nothing of this change.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
