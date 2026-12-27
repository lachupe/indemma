---
id: "FIX.2098"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Status icons"
verification: {"scenario": "Hints with the shipped slot keys read as decided, by skill_slots_smoke"}
topic_plan: "self"
fast_check: "skill_slots_smoke"
deep_check: "landing gate"
implementers: ["796d62fe-de2e-46c6-b48e-f342f1865d82", "Status icons"]
stage: "in-progress"
branch: "fix/slot-hints-1227"
worktree: "dreamy-mclean-8271e7"
assignment: {"session": "796d62fe-de2e-46c6-b48e-f342f1865d82", "name": "Status icons", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "dreamy-mclean-8271e7", "branch": "fix/slot-hints-1227", "started": "2026-12-27T15:34:18Z"}
---

# FIX.2098 — skill_slots_smoke is red: its hints expect no slot key, F1-F12 are bound
## Goal and scope

Request: found by the landing gate's smokes on 2026-12-27, no request in game
Outcome: The hints of the skill and spell cells read as intended where F1-F12 are bound to the slots.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The hints of the skill and spell cells read as intended where F1-F12 are bound to the slots.
- skill_slots_smoke passes, and no check is loosened.

## Validation

- `tests/skill_slots_smoke.gd`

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

## Found 2026-12-27

Four checks are red on integration/client-fixes-1227 @ 29be96f909 and the same four on fix/hud-reds-1227 @ 6b38fdad32: each hint now begins with the slot's key ('F1 · bash orc · Fair') where the check expects none. Likely, not tried: the F1-F12 slot bindings of FEAT.786 (cfed7408d8), which this smoke was not changed for. Not run on plain main.
