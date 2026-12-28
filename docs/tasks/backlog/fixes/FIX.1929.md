---
id: "FIX.1929"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the light of the 173 roofed rooms is the same before and after their ways are found"}
topic_plan: "self"
fast_check: "lighting_smoke"
deep_check: "pictures of 1763 581 9169 9714 by day"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f236545866e1 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "af8832b89150", "verdict": "land", "check": ["lighting_smoke"], "remaining": "Look at 1763 and 581 after the bake.", "source": "storage/topics/bugfixing-1224b/review-independent-32.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1929 — A roofed room's own daylight is never read: rooms with sunlight in their words, or with a roof that is gone or holed, are lit like closed ones
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A roofed room without the DARK flag has the daylight its own words give it; with silent words, a roof that is gone, half or holed gives it (1763 581 9714). 9169 is flagged DARK and stays dark.
- An unfound way neither lights nor darkens a room, so the light gives no hidden way away (ADR 0504).
- Daylight through a window is FIX.1949, a question of look.
- FIX.1898 lands together with this.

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

Found by the review of FIX.1898 (storage/topics/bugfixing-1224b/review-independent-1898.md). MapLighting reads neither a room's words nor its roof_state; 822 roofed rooms without an open neighbour stand at exposure 0.25. Some rooms are bright today only because the light counts a hidden way beside them, and FIX.1898 ends that: 1763 A Grand Foyer (ample sunlight), 581 Shepherdess' Home (rich light on a sunny day), 9169 Scorched Mansion and 9714 Old Hobbit Mill (roof gone), five more with a holed roof, 12879 a hole in its words. FIX.1898 (ae629d9e90) waits for this ticket and lands with it. Related: FIX.1680 (the game cannot read whether a roof is whole), FIX.1526. The bake should decide 'own daylight' from the reading once; the game only reads it. Count all such rooms first.

## Independent review 2026-12-26 · af8832b89150 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: af8832b89150
- verdict: land
- check: lighting_smoke
- remaining: Look at 1763 and 581 after the bake.
- source: storage/topics/bugfixing-1224b/review-independent-32.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
