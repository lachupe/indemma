---
id: "FIX.1789"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No closed water bank stands over ground behind it that lies under its water"}
topic_plan: "self"
fast_check: "tests/test_water_bake.py"
deep_check: "whole-map count of such banks, before and after"
implementers: ["94d0fc3b-99c8-4447-9ed6-97f2287e419d", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
landed: "988ee8eceeeb 2026-12-27"
review: {"reviewer": "independent review subagent", "model": "opus", "day": "2026-12-26", "sha": "988ee8eceeeb", "verdict": "land", "check": ["test_hand_floor_water.py"], "remaining": "after the next bake: the bank south of 261 and 262 above 40.875, 87 over 89, the tower's foot toward 264", "source": "the fc21a57cc9 review, the same diff cherry-picked on main; gate --landing green on 988ee8ece", "topic": {}, "recorded_by": "94d0fc3b-99c8-4447-9ed6-97f2287e419d", "landed": "988ee8eceeeb 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1789 — The bank south of water room 262 stands alone over a flat that lies 2.4 m under the water level
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The cause of the low ground behind the bank south of 262 is named: the hand floors of 87 and 760 (HS.719, HS.725).
- No hand floor puts a dry room more than BANK_DROP_MOST under the water beside it: 87 and 760 before, none after (tests/test_hand_floor_water.py).
- The banks south of 261 and 262 have their ground behind them raised over the water (87 and 760 at 41.0 over 40.875); the next bake confirms it. Other low banks on the map come from other causes and are not this ticket (FIX.1842, FIX.1845 and the ones still to file; the whole-map count is not settled).

## Validation

Capture rooms: 262

tests/test_hand_floor_water.py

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

2026-12-26, from FIX.1773: another fault. The closed bank stands 41.8 to 44 over a flat at 38.5; the water level is 40.875; no dry room behind it (262 has exits only east 263 and west 261).

## Question for the user

- Raise the guard tower's trail end 87 and stables 760 from 38.5 to 41.0, so the ground stands over the river again (no hill comes back)? Recommended: yes.

## Note 2026-12-26

Cause: HS.719/HS.725 (MAPEDIT.1149) set 87 and stables 760 to 38.5, 2.4 under the Nan Duin (40.875) beside them; the tower plot south of 262 takes 87's floor. 1134 closed sides, 20 with land under water behind the crest; only 2 hand floors on the map lie under water (87, 760). No code changed; laptop storage/bugfix-1226/1789-findings.md.

## Note 2026-12-26

Cause: HS.719/HS.725 (MAPEDIT.1149) set 87 and stables 760 to 38.5, 2.4 under the Nan Duin (40.875) beside them; the tower plot south of 262 takes 87's floor. 1134 closed sides, 20 with land under water behind the crest; only 2 hand floors on the map lie under water (87, 760). No code changed; laptop storage/bugfix-1226/1789-findings.md.

## Note 2026-12-26

Decided by the user, 2026-12-26: "Yes, raise it" (87, HS.719, and stables 760, HS.725, from 38.5 to 41.0, just above the Nan Duin at 40.875). The question above is answered.

## Note 2026-12-26

Confirmed by the user, 2026-12-26: "Keep 41.0", after being told that the tower ground then stands about 3.5 over trail 89 (1.0 before) and about 5 over river room 264. To look at after the next bake: 87 over 89, the tower foot toward 264, the bank south of 261 and 262.

## Independent review 2026-12-26 · fc21a57cc970 · independent review subagent

- reviewer: independent review subagent
- model: opus
- day: 2026-12-26
- sha: fc21a57cc970
- verdict: land
- check: test_hand_floor_water.py
- remaining: after the next bake: the bank south of 261 and 262 above 40.875, 87 over 89, the tower's foot toward 264
- source: review of claude/fix-1789-tower-1226; gate green on the judged SHA (rented run claude-fix-1789-tower-1226-1226-104746-1625481)
- recorded_by: 94d0fc3b-99c8-4447-9ed6-97f2287e419d

## Independent review 2026-12-26 · 988ee8eceeeb · independent review subagent

- reviewer: independent review subagent
- model: opus
- day: 2026-12-26
- sha: 988ee8eceeeb
- verdict: land
- check: test_hand_floor_water.py
- remaining: after the next bake: the bank south of 261 and 262 above 40.875, 87 over 89, the tower's foot toward 264
- source: the fc21a57cc9 review, the same diff cherry-picked on main; gate --landing green on 988ee8ece
- recorded_by: 94d0fc3b-99c8-4447-9ed6-97f2287e419d

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
