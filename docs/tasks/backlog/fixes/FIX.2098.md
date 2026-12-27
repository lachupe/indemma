---
id: "FIX.2098"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Hints with the shipped slot keys read as decided, by skill_slots_smoke"}
topic_plan: "self"
fast_check: "skill_slots_smoke"
deep_check: "landing gate"
implementers: ["796d62fe-de2e-46c6-b48e-f342f1865d82", "Status icons", "Status icons: the scroll, and a wound that stays"]
landed: "211262ed92ea 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "8375167d8e51", "verdict": "land", "check": ["skill_slots_smoke", "bottom_bars_smoke"], "source": "<storage>/reviews-1227/review-fix-2098.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "211262ed92ea 2026-12-27"}
stage: "live"
stage_note: "Missing to close: a review of what landed (it judged 8375167d8e51, the work is 211262ed92ea) \u00b7 planned: scenario \u00b7 Hints with the shipped slot keys read as decided, by skill_slots_smoke"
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

## Cause and fix

The hints are as decided, the checks were stale. FEAT.786 (ADR 0483 item 13) ships F1 to F10 and F12 on the slots, and hud-and-input.md, Key hints, says a hint gives the key bound now, what a click does, or both; a cell shows its key in the corner, so its hint gives only the command. Only this smoke shows the rows outside cells. Its four checks now expect the shipped key once; the player's own key is tested with 9 and wins over the shipped F2; bottom_bars_smoke holds that a cell's hint begins with the command. No game code changed.

## Independent review 2026-12-27 · 8375167d8e51 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 8375167d8e51
- verdict: land
- check: skill_slots_smoke, bottom_bars_smoke
- source: <storage>/reviews-1227/review-fix-2098.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
