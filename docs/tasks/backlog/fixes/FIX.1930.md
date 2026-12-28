---
id: "FIX.1930"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "an unfound hidden side is laid like its neighbours, checked over all of them by a smoke"}
topic_plan: "self"
fast_check: "hidden_house_side_smoke"
deep_check: "two pictures, unfound and found"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f236545866e1 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "c71329bbe3e3", "verdict": "land", "check": ["room_windows_smoke"], "remaining": "11 sides in no whole wall.", "source": "storage/topics/bugfixing-1224b/review-independent-34.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1930 — The side of a hidden way gets no window while the walls like it do, which tells of the way
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Before it is found, the side of a hidden way looks like the ordinary walls beside it, windows included: nothing marks it (ADR 0504).
- Once found, the way is drawn with its door and no window is left over it.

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

## Finding

Found by the review of FIX.1898, read from the code, not looked at in a picture: room_windows.gd:38 open_outside() returns false when room_table.leads() has a way on that side, also when the player has not found it (ADR 0504). Weak and older than FIX.1898. Ask MapCatalogue.known_targets() as the light does now; then decide what stands there once the way is found, so that no window sits in a door's place. Count the sides first.

## Independent review 2026-12-26 · 0ed13f4a91d9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 0ed13f4a91d9
- verdict: hold
- check: room_windows_smoke
- remaining: 16 sides covered on the other face only: count, then mend
- source: storage/topics/bugfixing-1224b/review-independent-28.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · c71329bbe3e3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: c71329bbe3e3
- verdict: land
- check: room_windows_smoke
- remaining: 11 sides in no whole wall.
- source: storage/topics/bugfixing-1224b/review-independent-34.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
