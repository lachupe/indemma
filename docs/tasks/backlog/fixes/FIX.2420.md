---
id: "FIX.2420"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "Each late or repeated answer is told once in the right place"}
topic_plan: "self"
fast_check: "command_state_smoke examine_popup_smoke loot_dialog_smoke"
deep_check: "landing gate"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "514d6a50e0", "verdict": "land", "check": ["command_state_smoke", "examine_popup_smoke", "loot_dialog_smoke", "effects_strip_smoke", "character_sheet_smoke"], "source": "<storage>/topics/bugfixing-1230/review-332.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "fix/bugs-client-1231"
worktree: "mume3d-bf-1784"
stage_note: "In the client bundle fix/bugs-client-1231 @ 2e3b7bc507, tests green, reviewed LAND; waits for the landing."
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/bugs-client-1231", "started": "2026-12-31T03:40:07Z"}
---

# FIX.2420 — Late or repeated answers after an unclear command are shown in the wrong place or twice
## Goal and scope

Request: found by the independent review of FEAT.719 on 2026-12-30, not asked for by the user.
Outcome: the four rare cases listed below say the right thing once, in the right place. Nothing else changes.
Depends on: FEAT.719 landed.
Constraints: client code only, no bake; the state of a command is the core's (protocol spec section 38), no clock in the client.

## Acceptance

- Each of the four cases of the second review below behaves as its line says, each with a check that was red before.
- Cases 5 and 6 of the third review are cured the same way, or left with the reason.

## Validation

`command_state_smoke` (1 and 4), `examine_popup_smoke` (2), `loot_dialog_smoke` (3): one new check each.

## Findings of the second review of FEAT.719 (4d902897ce)

None of these blocks FEAT.719; all are rare. Builds on feat/719-command-marks-1230. 1. trade_state.gd on_lines() emits operation_changed also when the outcome did not change: with the shop window closed, more words on an unclear mend or purchase say "No clear answer" again and ask for the carried list again. Emit only at a changed outcome. 2. examine_popup.gd settle_consider(): after a Consider that ended without a verdict, a typed consider of another figure would be shown in the open dialog. 3. loot_dialog.gd close() keeps _doubted: a late answer can land on the receipt of a list opened again within about 5 s. 4. trade_state.gd correct(): a Retire refused at its second step reads "1 of 2 went; stopped" and not a red cross with MUME's words.

## Findings of the third review of FEAT.719 (24c04deb1b)

5. effects_strip.gd:274: a good effect's row is greyed while a recast waits for MUME, so its card cannot be opened by a click until the answer comes. 6. character_sheet.gd:147: a sheet closed during its read can show a question mark on Refresh when opened again within 3 s. Correction to the message of 24c04deb1b: quiet_looks_smoke was seen red on the feat/770 base; that main itself is red is read from a61ac58a9e, not run.

## Independent review 2026-12-31 · 514d6a50e0 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 514d6a50e0
- verdict: land
- check: command_state_smoke, examine_popup_smoke, loot_dialog_smoke, effects_strip_smoke, character_sheet_smoke
- source: <storage>/topics/bugfixing-1230/review-332.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
