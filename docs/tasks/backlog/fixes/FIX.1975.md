---
id: "FIX.1975"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no side with a kit window piece gets RoomWindows' windows, counted over the map"}
topic_plan: "self"
fast_check: "room_windows_smoke"
deep_check: "picture of 1627 from the west"
landed: "478685c19759 2026-12-27"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "9de5eea06f22", "verdict": "land", "check": ["room_windows_smoke"], "remaining": "picture after the landing", "source": "storage/topics/bugfixing-1224b/review-independent-47.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "478685c19759 2026-12-27"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1975 — Outside, shuttered square windows are drawn over a kit wall's own arched windows (1627 west)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A wall whose kit piece has a window of its own gets no second window from RoomWindows on it (1627 west).
- Counted over all sides, before and after; walls without a kit window keep theirs.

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

## Origin, 2026-12-27

Seen in FIX.1949's pictures (seen-1949/sheet.png, out1627). RoomWindows does not know the kit's window pieces; WallKits.window_share now owns that lookup. About 22 rooms, not counted.

## Independent review 2026-12-27 · 968aac4e5c2c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 968aac4e5c2c
- verdict: hold
- check: room_windows_smoke
- remaining: outer_side() put back to its old rule (done @ 3aeaf12fd4), room_windows_smoke and murals_smoke green on main
- source: storage/topics/bugfixing-1224b/review-independent-46.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 9de5eea06f22 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 9de5eea06f22
- verdict: land
- check: room_windows_smoke
- remaining: picture after the landing
- source: storage/topics/bugfixing-1224b/review-independent-47.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
