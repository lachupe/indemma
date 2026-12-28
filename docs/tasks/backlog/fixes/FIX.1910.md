---
id: "FIX.1910"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no house plot stands in a pit, counted over all plots"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures of 120175"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f236545866e1 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "76627bb9d623", "verdict": "land", "check": ["test_frame_land.py"], "remaining": "Look at 120175 after the bake.", "source": "storage/topics/bugfixing-1224b/review-independent-35.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1910 — A flat-topped wedge of raw earth stands between a house and the next room (120175)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No wedge or box of raw earth stands in the gap between two rooms (120175): open land eases from one floor to the other at a terrace's grade; a gap too narrow for it keeps the step at the higher room's own edge.
- Steps over 2.0 between dry neighbour points are counted over all frames by class, before and after (9905 -> 6095).
- Corrected 26 Dec: no house plot stood in a pit; the earlier figures were absolute heights of the land.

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

## Decisions and evidence

From FIX.1886 (storage/topics/bugfixing-1224b/1886-findings.md): 120175 has a plot record and no socket record; the land round it stands 2.2 to 7.9 above its floor, cut by under_plot. Not looked at in a picture by Bugfixing.

## The pit was a misreading

26 Dec: by picture there is no pit; 2.2 to 7.9 were absolute heights. What is wrong is an earth wedge, 7.88 against 5.58, already in the baked frame_land.bin, not from FIX.1886's function. Picture storage/topics/bugfixing-1224b/seen-1910/120175-bearing135.png, notes 1910-findings.md.

## Independent review 2026-12-26 · ee9681b75c2e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ee9681b75c2e
- verdict: hold
- check: test_frame_land.py
- remaining: Steps moved, not cured: 533 at a room's own floor edge (max 12.67), 249 between outer land and the lowered spread's rim (max 11.5).
- source: storage/topics/bugfixing-1224b/review-independent-31.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 76627bb9d623 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 76627bb9d623
- verdict: land
- check: test_frame_land.py
- remaining: Look at 120175 after the bake.
- source: storage/topics/bugfixing-1224b/review-independent-35.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
