---
id: "FIX.1936"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no doorway of an unfound covered way is drawn for the room that covers it, counted over all such ways by a smoke"}
topic_plan: "self"
fast_check: "hidden_house_side_smoke"
deep_check: "pictures of 1590 and 1691, unfound and found"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "a2bc41d15cf7 2026-12-27"
landed_work: "601f7ec112cc"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "b8ca68a568af", "verdict": "land", "check": ["hidden_way_other_room_smoke"], "remaining": "none blocking; a test that the exit mark returns once found", "source": "storage/topics/bugfixing-1224b/review-independent-47.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "a2bc41d15cf7 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1936 — A hidden way gives itself away: its doorway arch shows through the faded near wall before it is found (1590 south, 1691 north)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- While the figure stands in the room that covers the way, no part of the doorway (arch, frame, leaf) is seen from any camera, faded near wall included, until the way is found.
- From the other room, where the door is described openly, the door is drawn as before.
- Every way covered on one face and open on the other is counted and checked by a smoke.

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

## Found

26 Dec with FIX.1930. Pictures: storage/topics/bugfixing-1224b/seen-1930/unfound-found.jpg, left column (not found). 1590 south: a = 1583 north secret without a cover, b = 1590 south secret with a cover. 1691 north likewise with 1631 south. 415 ways in one frame have a cover on one face and none on the other (upper bound, counted in ways.json.gz of the old world; not all have a wall that fades). ADR 0504.

## First part cured, 2026-12-26

fix/1922-wall-gaps-1226 @ c71329bbe3: 178 faces in a whole wall no longer show the way from the other room before it is found (177 changed by a visit next door before, 0 after). 435 faces in no whole wall not judged yet; 827 east draws nothing even when found. Pictures storage/topics/bugfixing-1224b/seen-1936/sheet.png, notes 1936-findings.md.

## Independent review 2026-12-26 · c71329bbe3e3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: c71329bbe3e3
- verdict: land
- check: hidden_way_other_room_smoke
- remaining: 435 faces in no whole wall; the kerb opened by StreetDressing after a visit next door.
- source: storage/topics/bugfixing-1224b/review-independent-34.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · f3e58f21b854 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: f3e58f21b854
- verdict: hold
- check: hidden_way_other_room_smoke
- remaining: 16 kit walls gain a gate or gap piece after a visit next door; 8 kerbs open; 51 leaf covers not hung.
- source: storage/topics/bugfixing-1224b/review-independent-37.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · b8ca68a568af · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: b8ca68a568af
- verdict: land
- check: hidden_way_other_room_smoke
- remaining: none blocking; a test that the exit mark returns once found
- source: storage/topics/bugfixing-1224b/review-independent-47.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
