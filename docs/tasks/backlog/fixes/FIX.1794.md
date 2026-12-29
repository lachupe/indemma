---
id: "FIX.1794"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "words that lay trees on a water room's banks draw them on dry ground"}
topic_plan: "self"
fast_check: "test_desolation.py"
deep_check: "whole-map count of water rooms naming fallen trees"
implementers: ["13c354b5-cca4-4e4d-95bf-bf3309e5ab06", "Bugfixing laptop"]
review: {"reviewer": "independent subagent", "model": "opus", "day": "2026-12-26", "sha": "bc7e19d8d59f", "verdict": "land", "check": ["cover_trunk_way_smoke", "test_desolation.py"], "remaining": "no bake was run: after the next bake look at 18606 and count pieces in every room lay_banks wrote to", "source": "storage/bugfix-1226/1793-1794-review.md", "topic": {}, "recorded_by": "13c354b5-cca4-4e4d-95bf-bf3309e5ab06"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1794 — Water rooms 18606 and 22340 name fallen trees on their banks and draw none, because a water room has no cover record
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 18606 draws fallen trees on dry ground on its stream banks, none in the water or across a way.
- 22340 and 98128 are either drawn right or shown to be no fault.

## Validation

test_desolation.py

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

2026-12-26, from FIX.1779 (storage/topics/bugfixing-1224b/1779-findings.md): 18606 has trees on the stream banks; 22340 is to be checked with it.

## Independent review 2026-12-26 · bc7e19d8d59f · independent subagent

- reviewer: independent subagent
- model: opus
- day: 2026-12-26
- sha: bc7e19d8d59f
- verdict: land
- check: cover_trunk_way_smoke, test_desolation.py
- remaining: no bake was run: after the next bake look at 18606 and count pieces in every room lay_banks wrote to
- source: storage/bugfix-1226/1793-1794-review.md
- recorded_by: 13c354b5-cca4-4e4d-95bf-bf3309e5ab06

## Note 2026-12-26

Checked by the lead 2026-12-26: claude/fix-1793-1794-fallen-trees-bf3e13 @ 3738e2bf91 is ready. Its gate is red only in way_models_walk_smoke (105226 north, 8020 north) and test_step_folders.py; the walk smoke fails on bare f66f798a0d in the same lines. It waits for joint 1225k to land and then goes to the landing with FIX.1802 and FIX.1792's lamp half.

## Note 2026-12-26

26 Dec: this ticket's finished part is merged in fix/bugfixing-laptop-1226d @ 14946d5e74810aee0706fcd5e777e9e8ba2e6358, handed to Bake maintenance for the next bake. The ticket stays open for the rest. Its first working branches were deleted after the merge.

## Seen after nb2 (2026-12-27)

Pictures of main afe17b05de in <storage>/bugfix-1226/landed-nb2, looked at by Bugfixing laptop. 18606 from above: a lying log and stumps on the dry bank, none in the water or on a way. Little wood for a text that names fallen trees, but the rule works. 22340 and 98128 not pictured.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
