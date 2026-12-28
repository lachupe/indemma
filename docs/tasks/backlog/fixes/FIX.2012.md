---
id: "FIX.2012"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in the count and in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
landed: "aa6f7ab4b59f 2026-12-28"
landed_work: "aa6f7ab4b59f"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "57462a6cf268", "verdict": "land", "check": ["frame_land_made_up_smoke"], "remaining": "a look at the landed wet corners", "source": "storage/topics/bugfixing-1224b/review-independent-105.md", "landed": "aa6f7ab4b59f 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2012 — 176 toothed corners of cliff edges remain where the land touches a room, water or a shell
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The toothed corners of cliff edges beside rooms, water and shells (176: 150, 20, 6) are counted by a tool anyone can run again, and fall to 0 or each rest is named with its reason.
- The edge of a cliff meets a room, water or a shell in one clean line; no floor of a room and no bank of water moves.
- Pictures of three of the worst places before and after.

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

## Evidence

Left over from FIX.1953 (e79073ca00), whose join_cliffs() covers corners with four open, dry points: 176 toothed corners outside that set, 150 beside rooms, 20 beside water, 6 beside shells, 0 at Fornost. Source: storage/topics/bugfixing-1224b/1953-findings.md

## Decisions and evidence

28 Dec: before and after pictures accepted (Grey Havens by 1765: dashed cracks gone, a square tooth now a slope). Branch fix/2012-wet-corner-1227 @ f78597515e, gate passed (591 s), no bake of its own. Lands after fix/bugfixing-laptop-1227m; review 95 asked.

## Independent review 2026-12-28 · f78597515e0a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: f78597515e0a
- verdict: hold
- check: frame_land_made_up_smoke
- remaining: The wall's foot beside a shore corner must take the corner's joined height (5 places); a red test; a new gate.
- source: storage/topics/bugfixing-1224b/review-independent-95.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec: the wall's foot now takes the joined corner height (d588bc6ea3, red test 79e1ed9b53): 7 of 5908 foot ends were off by at most 0.125, now 0. A frame without water skips the scan (Moria 1287 to 1166 ms, as before the fix). Gate passed (553 s) on 077195cf0a. No picture shows a gap that small; accepted on the count. Review 100 asked.

## Independent review 2026-12-28 · 077195cf0aa3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 077195cf0aa3
- verdict: land
- check: frame_land_made_up_smoke
- remaining: The landing, after fix/bugfixing-laptop-1227m.
- source: storage/topics/bugfixing-1224b/review-independent-100.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 57462a6cf268 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 57462a6cf268
- verdict: land
- check: frame_land_made_up_smoke
- remaining: a look at the landed wet corners
- source: storage/topics/bugfixing-1224b/review-independent-105.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
