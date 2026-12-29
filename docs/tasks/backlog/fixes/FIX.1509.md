---
id: "FIX.1509"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"scenario": "The 16 workshop rooms below Ost-in-Edhil show finished stone and no other room changes"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Census of moved rooms"
deep_check: "Look at the 16 rooms after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "main"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24); not started"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "main", "started": "2026-12-24T21:55:38Z"}
track: "House kit track"
---

# FIX.1509 — 16 rooms of finished stonework below Ost-in-Edhil stand in bare rock, because a kit is voted per space
## Goal and scope

Request: Title of the ticket; notes of 2026-12-22 (census fix1509-census.txt, ds-d5b-answer.md).
Outcome: The 16 rooms of finished stonework below Ost-in-Edhil get their stone walls instead of bare rock, although a kit is voted per space. Two rules were tried by census and refused: a vote by connected part changes 410 other rooms; 'a dressed room does not vote' changes 33 dressed rooms and 4 others. Idea for later: a hand row that names the 16 workshop rooms as a group that votes only for itself.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The 16 workshop rooms below Ost-in-Edhil show finished stone walls, not bare rock.
- No other room changes (the census count of moved rooms for the chosen rule is 0 outside the group).

## Validation

Census of moved rooms before any bake; tests: not named, not decided. The 16 rooms are listed in the census file, not in the ticket.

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

## Note 2026-12-22

2026-12-22: a vote by connected part changes 410 other rooms (fix1509-census.txt), refused. Next: the hand's dressed row counts for its own room only and does not vote.

## Note 2026-12-22

2026-12-22, two rules tried by census and refused, nothing built: a vote by connected part changes 410 other rooms; 'a dressed room does not vote' changes 33 dressed rooms and 4 others (ds-d5b-answer.md), because many owe their whole walls to the vote. Next idea, for later: a hand's row that names the 16 workshop rooms as one group of their own, so that only this group votes for itself. Not for the next package.
