---
id: "FIX.1556"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Fix 1580 and 1556"
verification: {"scenario": "space_shell_smoke green on main's map"}
topic_plan: "self"
fast_check: "tests/space_shell_smoke.gd"
deep_check: "landing gate"
implementers: ["4bda539e-949c-4e9a-bdae-ecdf05800a6b", "Fix 1580 and 1556"]
stage: "in-progress"
branch: "fix/1556-tower-wall-1223"
worktree: "fix-1580-1556-ac1e8b"
assignment: {"session": "4bda539e-949c-4e9a-bdae-ecdf05800a6b", "name": "Fix 1580 and 1556", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1580-1556-ac1e8b", "branch": "fix/1556-tower-wall-1223", "started": "2026-12-23T20:23:16Z"}
---

# FIX.1556 — One of the guard tower's own walls draws from outside, at the East Gate (space_shell_smoke)
## Goal and scope

Request: space_shell_smoke, red on the landed world of be9342e04f, twice (Tests role, 2026-12-23).
Outcome: From outside, no inner wall of a miniature under its model is drawn; inside they are.
Depends on: none
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From 120219 none of space:guard-tower's own walls is drawn, before going in and after coming back (tests/space_shell_smoke.gd).
- Inside the tower its walls are drawn.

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

## Found

2026-12-23, Tests role, on the landed world of be9342e04f (headless, test machine): space_shell_smoke is red with 2 of 34 checks: 'From 120219 none of space:guard-tower's own walls is drawn: 16 laid, 1 drawn' and 'Back in 120219 they are hidden again: 16 laid, 1 drawn'. The same two reds twice, with and without FIX.1541's land file, so that change is not the cause. The smoke is not in tests/land_tests.txt, so the landing did not see it. Not looked into: which of the 16 wall holders draws, whether it is a wall the tower shares with the gate room 120219 (then the test's inner_walls() counts too much) or a real wall inside the model, and which commit began it (last landed change to local_spaces.gd: 2026-12-22, FEAT.692 and FIX.1503). Logs: storage/test-review-1221/fix1541/trial/space_shell_smoke.log.

## Red on main 2026-12-23

space_shell_smoke red on main c63e3ed04 (source A: rented machine, session c330392c, board 398f74604f84) and main 0206afb274 (source B: arch map tier): room 120219, one wall of space:guard-tower still drawn from outside.
