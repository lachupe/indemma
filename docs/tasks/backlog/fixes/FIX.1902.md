---
id: "FIX.1902"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"test": "red before the cure, green after"}
topic_plan: "self"
fast_check: "rule test of the changed decision"
deep_check: "whole-map count before and after, and landing gate"
stage: "in-progress"
branch: "claude/fix-1902-1914-misread-texts-662018"
worktree: "eloquent-montalcini-c31023"
assignment: {"session": "5e341e68-4e1d-42c8-b985-b59ab043149b", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "eloquent-montalcini-c31023", "branch": "claude/fix-1902-1914-misread-texts-662018", "started": "2026-12-26T20:51:19Z"}
implementers: ["5e341e68-4e1d-42c8-b985-b59ab043149b", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
review: {"reviewer": "indemma-reviewer (fresh subagent)", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "a5d8d52e3764", "verdict": "land", "check": ["test_denied_props.py"], "remaining": "smell of fungus and a torch's ray of light are not read as denials; no visible change, 105777's torch was never baked", "source": "bugfix-1226/review.md, round 2", "topic": {}, "recorded_by": "5e341e68-4e1d-42c8-b985-b59ab043149b"}
---

# FIX.1902 — Rooms whose words deny a thing get it drawn: "No torches light it" draws torches (105777)
## Goal and scope

Request: found 2026-12-26 (## Found); the user, 2026-12-26: "Start misread texts", "fix bugs AT ROOT CAUSE".
Outcome: a thing the words of a room deny is not drawn, for every prop kind and every room; no room list.
Depends on: none; feat/orc-walls-776-1226 changes the same file bake/props/decide.py.
Constraints: readings follow the words; one owner for reading a denial.

Fact and owner: what props the words of a room ask for: bake/props/decide.py, data/props/registry.json.

## Acceptance

- Room 105777 gets no torches without a hand row.
- Over the whole map no room gets a prop its sentence denies; sentences with a negative word that do not deny the prop keep it (counted lists before and after).

## Validation

test_denied_props.py (new; the lead names it, the worker may rename it here): red before, green after. Whole-map count before and after. Landing gate. After the bake: 105777.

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

## Found

26 December, room 105777 Slave Chambers: "No torches light it, and no furnishings can be found on the dusty floor" and torches are built. Suppressed by hand on feat/orc-holds-776-1226; the word rule for torches (and likely its sisters) must read a denial. Measure: every room whose sentence denies a prop it gets.

## More

Found with it: none yet; measure before curing.

## Note 2026-12-26

No visible change to look for: room 105777's torch was only in the word rules' raw answer and was never baked (torch has words_fill false). The cure is in the word rules and the reading quotes (words.denied); baked prop items 30157 before and after. The orc branches' hand suppression for 105777 is not needed for the bake.

## Independent review 2026-12-27 · a5d8d52e3764 · indemma-reviewer (fresh subagent)

- reviewer: indemma-reviewer (fresh subagent)
- model: claude-opus-5-6
- day: 2026-12-27
- sha: a5d8d52e3764
- verdict: land
- check: test_denied_props.py
- remaining: smell of fungus and a torch's ray of light are not read as denials; no visible change, 105777's torch was never baked
- source: bugfix-1226/review.md, round 2
- recorded_by: 5e341e68-4e1d-42c8-b985-b59ab043149b
