---
id: "FIX.1727"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Entering a room with a heap, nobody walks off the heap's place in view"}
topic_plan: "self"
fast_check: "the crowd placing smoke"
deep_check: "landing gate; pictures where a room is named"
landed: "6fa095fb78fb 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "4e084c3ac590", "verdict": "land", "check": ["ground_entry_smoke"], "remaining": "a follower walking in during the 40-80 ms before the first listing can jump", "source": "storage/topics/bugfixing-1224b/review-independent-1727.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "6fa095fb78fb 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1727 — Entering a room with things on the floor, people walk off the heap's place in view
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Entering a room with things on the floor, nobody is drawn on the heap's place and then walks off it in view.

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

## Cause, from the review of FEAT.756, 2026-12-25

S3, read in the code, not seen in motion. Room.Contents comes after the position: Navigator.place_people() lays the crowd with nothing lying there, then GroundItemsView.lying_changed calls RoomOccupants.set_lying(), which walks (relayout(true)) whoever stands on the heap's place. Way out: the first contents of the room just entered put people in place at once; only a later drop walks them. Needs GroundItems to tell the first contents from a drop, not a timer. Cosmetic.

## Independent review 2026-12-25 · 4e084c3ac590 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4e084c3ac590
- verdict: land
- check: ground_entry_smoke
- remaining: a follower walking in during the 40-80 ms before the first listing can jump
- source: storage/topics/bugfixing-1224b/review-independent-1727.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
