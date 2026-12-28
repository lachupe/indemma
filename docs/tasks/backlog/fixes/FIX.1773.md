---
id: "FIX.1773"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "From the stored camera at 1378 no pale torn shard stands on the south-east bank"}
topic_plan: "self"
fast_check: "a made-up bank beside a stream channel"
deep_check: "whole-map count of steps inside one plan cell, before and after"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "8d8984495c88 2026-12-27"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "36a0ea949df7", "verdict": "land", "check": ["test_water_bake.py", "test_water_verdict.py"], "remaining": "landing; bake; look at 1378, 1199 north, 14889 west, 101600 east", "source": "storage/topics/bugfixing-1224b/review-independent-1773.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "8d8984495c88 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1773 — Pale straight-edged shards of land on the river bank south-east of 1162
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From the stored camera of request 8374f7f73ebadac0319322d008e30b8e (room 1378) no pale torn shard stands on the south-east bank.
- The bake step that writes the steps in the ground is named, with a count over the whole map before and after.

## Validation

Capture rooms: 1378, 1162, 5706, 111064, 11597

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

2026-12-26, split from FIX.1473 (Bugfixing). Proven: the land draws them (gone with '#hide land', there with every other layer hidden; storage/rented/results/main-1226-011723-4062971/pics). Guess, not traced: height_fine.bin around 1197, 1378, 1381 steps several metres inside one 2 m plan cell beside a stream channel. First step: a whole-map count of such steps and the bake step that writes them. FIX.1770 (pyramid at 5706) and FIX.1694 (pyramid at 111064) may be the same thing. Notes: storage/topics/bugfixing-1224b/1473-findings.md.

## Decisions and evidence

2026-12-26: cause proven by replay on the baked data: closed_side_banks() (bake/water/water_bake.py) raises the bank of a closed water side but skips the dry room's stand box; where the box starts one point behind the strip the bank is one point wide with nothing behind it. 174 of 1134 closed sides, 370 points. Bugfixing decided: give the bank a back (option A), R6 unchanged. Notes: storage/topics/bugfixing-1224b/1773-findings.md.

## Independent review 2026-12-26 · 36a0ea949df7 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 36a0ea949df7
- verdict: land
- check: test_water_bake.py, test_water_verdict.py
- remaining: landing; bake; look at 1378, 1199 north, 14889 west, 101600 east
- source: storage/topics/bugfixing-1224b/review-independent-1773.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Seen in the new world

2026-12-26, world of nb1226, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-163609-247617/pics (1378 1199 116680 100982 118996 117186 12906 14889 101600): no pale straight-edged shard on the banks. The stored camera itself was not used.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
