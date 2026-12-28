---
id: "FIX.1725"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "116587 north and 38534 south: the doorway shows the dark way in, no earth or land in its opening"}
topic_plan: "self"
fast_check: "a rule test of the land at an underground doorway"
deep_check: "landing gate; pictures where a room is named"
landed: "da5808877dec 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "9b69215f8cb7", "verdict": "land", "check": ["face_opening_smoke"], "remaining": "the landing; a secret way on the room's own side stays shut once found", "source": "storage/topics/bugfixing-1224b/review-independent-1725.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "da5808877dec 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1725 — Underground doorways filled with orange earth: the surrounding land of the place stands on the doorway's plane (10 of 34 checked, e.g. 116587 north, 38534 south)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 116587 north and 38534 south: the doorway shows the dark way in, no earth or land stands in its opening.
- The doorways of the same fault are counted over the whole map before and after; none is left with land in its opening.

Capture rooms: 2

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Origin, 2026-12-25

Found with FIX.1718, pictures in storage/topics/bugfixing-1224b/1718-after.png (116587, 38534). Owner: src/runtime/world/frame_land.gd about line 782 (InstanceSurround/Body/FrameLand/Land). By a ray probe on the 34 cut doorways: 116587 N S, 116597 W E, 38064 W, 38126 S, 38534 S, 38539 N E, 95081 E are filled; 37396 W, 38128 W N have surround rock about 1 unit behind; 60809 60835 60836 60840 were not checked. Also open: six ways with a door (102852 W, 104156 E N, 120172 E, 117713 S, 109551 W) keep the room's own face behind the open door. FIX.711 changes frame_land.gd too: start after it. Acceptance: the land leaves these openings free, and nothing shows a secret way.

## Also from the review of FIX.1718

The own face also stays in the opening of a found secret way (7 sides) and of an open door (6 sides), as before; 16 ways into the room next door are not covered, in 5 of them the far room is level and nothing cuts; 104156 west has a 0.68 high face in the foot of an open way by the records (not seen).

## Independent review 2026-12-25 · da5808877dec · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: da5808877dec
- verdict: land
- check: face_opening_smoke
- remaining: cost not measured; the black openings 116587 north and 38534 south looked at with light
- source: storage/topics/bugfixing-1224b/review-independent-1725.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 9b69215f8cb7 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 9b69215f8cb7
- verdict: land
- check: face_opening_smoke
- remaining: the landing; a secret way on the room's own side stays shut once found
- source: storage/topics/bugfixing-1224b/review-independent-1725.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
