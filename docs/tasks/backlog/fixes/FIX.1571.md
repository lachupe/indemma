---
id: "FIX.1571"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Landed tickets wrongly reopened by the room check"
verification: {"test": "An unchanged print reopens a ticket only when the landing baked and its work feeds the bake"}
topic_plan: "self"
fast_check: "tests/test_reopen_rule.py"
deep_check: "none"
review: {"reviewer": "fresh reviewer agent (indemma-reviewer), third round", "model": "opus", "day": "2026-12-23", "sha": "ecbd080c6c7e", "verdict": "land", "check": ["test_reopen_rule.py"], "source": "agent report to session FIX.1465, 1466, 2026-12-23; holds at c2564559ee and 2b13774f1b mended", "topic": {}, "recorded_by": "10891b12-1c87-4741-ab79-29a7d9ac4a96"}
implementers: ["10891b12-1c87-4741-ab79-29a7d9ac4a96", "FIX.1465, 1466", "Landed tickets wrongly reopened by the room check"]
stage: "baking"
branch: "fix/reopen-rule-1223@ecbd080c6c7e87e95df268591a886ea6ba911d02"
worktree: "cool-mccarthy-658afc"
stage_note: "package nb032b"
assignment: {"session": "10891b12-1c87-4741-ab79-29a7d9ac4a96", "name": "Landed tickets wrongly reopened by the room check", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "cool-mccarthy-658afc", "branch": "fix/reopen-rule-1223@ecbd080c6c7e87e95df268591a886ea6ba911d02", "started": "2026-12-23T17:11:23Z"}
---

# FIX.1571 — A landed client fix is reopened because its rooms printed the same, though the landing baked nothing
## Goal and scope

Request: session "Laptop Stabilization", 2026-12-23, for the goal Stabilize: landed fixes of windows, log, light and shaders were set back to open because their rooms "printed the same before and after the package".
Outcome: an unchanged room print counts against a landed ticket only where the print can show its work. A real no-change of a bake is still caught.
Constraints: ADR 0521 (what closes a ticket is unchanged); FIX.791 step 5 (a pass needs its room changed).

Fact and owner: landing.ticket_landed names the landed tickets; the print's word is `judge()` in tools/room_changes.py, the rule `not_baked()` in tools/land_stages.py.

## Acceptance

- A landing without a new bake (data/world/manifest.json as before) judges no ticket by unchanged rooms, tied tickets included.
- In a landing with a new bake, a ticket whose branch changed nothing the bake reads gets no word; one whose branch did, and whose rooms print unchanged, is open again.
- No word also removes an older word, so a passed picture check is not refused for it.

## Validation

test_reopen_rule.py

## Decisions and evidence

- Cause: `room_changes.judge()` gave every `Fixes:` ticket with a printed room a word, whatever the package was. `land_stages.hold_unchanged()` reopened on it and `verify_tickets.py apply` refused a pass on it.
- Measured on the seven packages that reopened tickets: afterbake3, nb7, nb031, nb4 and nobake1220-2 baked nothing (FIX.1000, 1266, 1268, 1377, 1378, 1379, 1436, 1502, PERF.18, PERF.185: wrongly judged). bake1300 and win2200-1220 baked, and their reopened tickets changed bake inputs (FIX.1131, 1353, 1355, MAPEDIT.206, 1023, 1472, 1495, 1497, 1500: judged as before). Corrected 2026-12-23: "judged as before" was not right for FIX.1131. The print does not hold particles, so its rooms could not show the change, and the reopening of 2026-12-22 was wrong (FIX.1583).
- Limit: where one commit names the tickets of a whole package, the files of that package count as the ticket's work, so the rule stays strict there.

## Handoff / resume

Branch fix/reopen-rule-1223. No bake.

## Note 2026-12-23

Named by FIX.1465 and FIX.1466's task; those two stay with session Bugfixing.

## Note 2026-12-23

Known limits, accepted: where a sub-branch was merged into a feature branch and the bake change came later on the feature branch, or where a second branch carries an early copy of the first and merges first, the innermost merge misses that bake work. The ticket then gets no word and its pictures decide; nothing is closed by it.

## Independent review 2026-12-23 · ecbd080c6c7e · fresh reviewer agent (indemma-reviewer), third round

- reviewer: fresh reviewer agent (indemma-reviewer), third round
- model: opus
- day: 2026-12-23
- sha: ecbd080c6c7e
- verdict: land
- check: test_reopen_rule.py
- source: agent report to session FIX.1465, 1466, 2026-12-23; holds at c2564559ee and 2b13774f1b mended
- recorded_by: 10891b12-1c87-4741-ab79-29a7d9ac4a96

## Note 2026-12-23

From the review, not blocking: a client commit made on the landing itself right before the package's own map edits shares their run and still counts as bake work; and a commit in that run is also looked up in later merges that took the landing in, which can add foreign files. Neither closes a ticket; both can only judge too strictly.
