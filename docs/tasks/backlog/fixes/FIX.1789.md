---
id: "FIX.1789"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"scenario": "No closed water bank stands over ground behind it that lies under its water"}
topic_plan: "self"
fast_check: "tests/test_water_bake.py"
deep_check: "whole-map count of such banks, before and after"
implementers: ["94d0fc3b-99c8-4447-9ed6-97f2287e419d", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "in-progress"
branch: "claude/fix-1772-1789-bridge-bank-d041b1"
worktree: "fix-1772-1789-bridge-bank-d041b1"
assignment: {"session": "94d0fc3b-99c8-4447-9ed6-97f2287e419d", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1772-1789-bridge-bank-d041b1", "branch": "claude/fix-1772-1789-bridge-bank-d041b1", "started": "2026-12-26T09:29:00Z"}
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
- No hand floor puts a dry room under the water beside it: 87 and 760 before, none after (tests/test_hand_floor_water.py).
- Closed sides with land under the water level behind the crest: 20 before. 261 and 262 south are cured (their floors are now 41.0, over the water at 40.875); 18 are left. Of those 14 are right as they are (7 within 0.6 of the level or over it, 7 fall, cliff and valley sides) and 4 have other causes, in tickets of their own: 71268, 708, 110809 (a dry room sharing no side with the water) and 118771 (a side room far under).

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
