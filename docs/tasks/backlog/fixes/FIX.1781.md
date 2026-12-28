---
id: "FIX.1781"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "On a warm start the first frame the player sees has both land pictures, also after a second map load"}
topic_plan: "self"
fast_check: "kit_load_smoke"
deep_check: "rented warm start with the panel's state and the land's textures frame by frame"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "8d8984495c88 2026-12-27"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "e49cc05c4abd", "verdict": "land", "check": ["kit_load_smoke"], "remaining": "landing", "source": "storage/topics/bugfixing-1224b/review-independent-1781.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "8d8984495c88 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1781 — The land is white for up to a few seconds when a start is warm, and stays white if a second map is loaded in the first seconds
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- On a warm start the player never sees land without its texture; the first frame shown has both land pictures.
- A second map loaded in the first seconds gets both land pictures.
- The warm start does not get noticeably longer; the time before and after is measured.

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

2026-12-26, left over from FIX.1763 (review storage/topics/bugfixing-1224b/review-independent-1763.md). (1) Between the rings' ready and the pictures' arrival the land has no texture: two frames, 3.8 s on the rented machine; whether the loading panel covers them was not seen in a picture. (2) Read from the code, not reproduced: MapWindow._exit_tree calls KitLoad.settle(false), which drops the waiting callbacks, so a second map loaded early keeps null pictures.

## Independent review 2026-12-26 · e49cc05c4abd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: e49cc05c4abd
- verdict: land
- check: kit_load_smoke
- remaining: landing
- source: storage/topics/bugfixing-1224b/review-independent-1781.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
