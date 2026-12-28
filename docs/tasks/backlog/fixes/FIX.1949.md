---
id: "FIX.1949"
kind: "fix"
status: "needs-verification"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a silent roofed room with a visible window has soft daylight by day, none by night, the same with and without its hidden ways found"}
topic_plan: "self"
fast_check: "lighting_smoke"
deep_check: "pictures of 10360 and 12035 by day and night"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "mume3d-bf-1787"]
landed: "c1478e733bc4 2026-12-28"
landed_work: "c1478e733bc4"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "7bd329665f", "verdict": "land", "check": ["lighting_smoke"], "remaining": "Landing; sunlit rooms being dimmer is a ticket of its own.", "source": "storage/topics/bugfixing-1224b/review-independent-90.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "c1478e733bc4 2026-12-28"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Landing; sunlit rooms being dimmer is a ticket of its own.; a review of what landed (it judged 7bd329665f, the work is c1478e733bc4) \u00b7 planned: scenario \u00b7 a silent roofed room with a visible window has soft daylight by day, none by night, the same with and without its hidden ways found"
---

# FIX.1949 — A roofed room with a visible window and silent words gets no daylight through it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- By day a roofed room with a visible window and silent words has soft daylight, weaker than a room whose words call it sunlit; at night the window gives none.
- DARK rooms stay dark; words that call a room dim or dark win over the window.
- Only windows the player sees count, and no unfound hidden way lights a room or changes its light (ADR 0504).
- Counted over all roofed rooms with a window, before and after.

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

## Origin, 2026-12-26

From the review of FIX.1929 (review-independent-32.md, point 10). About 69 of the 173 rooms FIX.1898 darkens have a window; 5 silent ones name one in their words: 10360 12035 2019 2805 8022. A question of look for the user first: how much light a window gives. The rule must use known ways only: RoomWindows.open_outside reads hidden exits too; building plans and house kits have no shared 'has a visible window' fact.

## Decision of the user, 2026-12-26

Asked: should a visible window let some daylight into a room whose words say nothing about light? The user: 'Would be great'. The question came with this recommendation: soft daylight by day, weaker than in a room whose words say it is sunlit; DARK rooms stay dark; hidden ways never count.

## Independent review 2026-12-27 · b6f18dffd385 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: b6f18dffd385
- verdict: land
- check: room_windows_smoke
- remaining: The user chooses the strength by pictures; recount at the head; tests of faces_room and the plan branch.
- source: storage/topics/bugfixing-1224b/review-independent-39.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Question for the user (answered 27 Dec 2026: 0.6 stays)

- How strong should window daylight be: 0.35, 0.6 or 0.85?

## Decisions and evidence

Strength 0.6, decided by the session Bugfixing on 27 Dec from seen-1949/strengths.png after the user's "Would be great"; the user can change the number.

## Decisions and evidence

The user on 27 Dec, shown the strengths: "Looks good to me, no opinion on the 4 presented strengths, really". 0.6 stays.

## Independent review 2026-12-28 · 7bd329665f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 7bd329665f
- verdict: land
- check: lighting_smoke
- remaining: Landing; sunlit rooms being dimmer is a ticket of its own.
- source: storage/topics/bugfixing-1224b/review-independent-90.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

Answered by the user on 27 Dec 2026, shown four strengths with 0.6 as the default: "Looks good to me, no opinion on the 4 presented strengths, really". So 0.6 stays. The user had agreed to window light on the footing that it is weaker than in a room whose words say it is sunlit; at 0.6 it is stronger (0.524 against 0.38 at noon), so a follow-up ticket lifts the sunlit rooms to at least that.
