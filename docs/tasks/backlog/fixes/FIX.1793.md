---
id: "FIX.1793"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "on a made-up way no lying trunk reaches across it"}
topic_plan: "self"
fast_check: "cover_trunk_way_smoke"
deep_check: "whole-map count of trunks across a way, before and after"
implementers: ["13c354b5-cca4-4e4d-95bf-bf3309e5ab06", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
landed: "3738e2bf91be 2026-12-27"
landed_work: "14946d5e7481"
review: {"reviewer": "independent subagent", "model": "opus", "day": "2026-12-26", "sha": "bc7e19d8d59f", "verdict": "land", "check": ["cover_trunk_way_smoke"], "source": "storage/bugfix-1226/1793-1794-review.md", "topic": {}, "recorded_by": "13c354b5-cca4-4e4d-95bf-bf3309e5ab06", "landed": "3738e2bf91be 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1793 — A lying trunk is kept off paths by its middle only, so its ends can lie across the way
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No lying trunk the ground cover lays reaches across a way, counted over the whole map.
- A room whose words name a lying tree keeps drawing one.

## Validation

cover_trunk_way_smoke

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

2026-12-26, from the review of FIX.1779 (storage/topics/bugfixing-1224b/review-independent-1779.md): cover_settle.gd tests a trunk against paths at its centre (0.32 m) while the trunk reaches about 1.8 m. Use the piece's reach, as the same file does for roofs. Count after the bake that brings FIX.1779.

## Independent review 2026-12-26 · bc7e19d8d59f · independent subagent

- reviewer: independent subagent
- model: opus
- day: 2026-12-26
- sha: bc7e19d8d59f
- verdict: land
- check: cover_trunk_way_smoke
- source: storage/bugfix-1226/1793-1794-review.md
- recorded_by: 13c354b5-cca4-4e4d-95bf-bf3309e5ab06

## Note 2026-12-26

Checked by the lead 2026-12-26: claude/fix-1793-1794-fallen-trees-bf3e13 @ 3738e2bf91 is ready. Its gate is red only in way_models_walk_smoke (105226 north, 8020 north) and test_step_folders.py; the walk smoke fails on bare f66f798a0d in the same lines. It waits for joint 1225k to land and then goes to the landing with FIX.1802 and FIX.1792's lamp half.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
