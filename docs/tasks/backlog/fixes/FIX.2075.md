---
id: "FIX.2075"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "Status icons: the scroll, and a wound that stays"
requests: ["2b5651b9ca065a59b5e5ede1add715b7"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "ticket smoke"
deep_check: "landing gate"
stage: "handed-over"
branch: "fix/status-icons-1227@33ab6f5002"
worktree: "dreamy-mclean-8271e7"
stage_note: "Holds integration/client-fixes-1227 @ 9362b6564f. 12 of 14 touched smokes pass; hud_palette_smoke (FIX.2089) and one check of effects_strip_smoke (FIX.2090) fail the same way on main 049c22b380. Needs indemma-libs fix/no-wounds-to-bind-1227 @ 7f1b952b1d"
assignment: {"session": "796d62fe-de2e-46c6-b48e-f342f1865d82", "name": "Status icons: the scroll, and a wound that stays", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "dreamy-mclean-8271e7", "branch": "fix/status-icons-1227@33ab6f5002", "started": "2026-12-27T14:28:43Z"}
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "796d62fe-de2e-46c6-b48e-f342f1865d82", "Status icons", "Status icons: the scroll, and a wound that stays"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "33ab6f500296", "verdict": "land", "check": ["effects_strip_smoke", "effect_bubbles_smoke", "bottom_bars_smoke"], "remaining": "no MUME end line is known for unable to quit (ends at next stat); pre-existing main failures on effects_strip_smoke (512 vs 516 width, FIX.2090) and hud_palette_smoke (FIX.2089)", "source": "<storage>/reviews-1227/review-status-icons.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2075 — The scroll icon beside the own status says nothing about what it is
## Goal and scope

Request (the user, in game, 2026-12-27): "what is this scroll in status bar of my chars avatar?"
Outcome: every icon in the status row says what it means on hover, and this one is recognisable or gone.

## Acceptance

- The scroll's meaning is named here; its hover says it in words.
- No icon of the row is without words.

## Validation

A smoke: every icon of the row has a tooltip.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/2b5651b9ca065a59b5e5ede1add715b7.webp`. It stood beside `standing` from about 13:13 on and stayed.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Cause and fix

Cause (session log of 2026-12-27 12:51): the scroll was Parchment.png, the stand-in CharacterEffects drew for any effect without a picture. From line 5106 (13:13:18) it stood for 'anger', from line 5926 (13:14:10, the stat begins at line 5925) for 'unable to quit', the name MUME's stat gives the no-quit lock. The tables knew only noquit and novoid, so it counted as a neutral effect and stood in the row under the bars. Fix: 'unable to quit' is a lock with the padlock, the word No quit and its own hover line, in the right-hand column; no stand-in picture is left, an effect without a picture shows its letters; a name not in the table has a hover line too. Test: effects_strip_smoke, every_icon_of_the_row_says_what_it_is. Open: it still ends only at the next stat, as no MUME line for its end is known.

## Independent review 2026-12-27 · 33ab6f500296 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 33ab6f500296
- verdict: land
- check: effects_strip_smoke, effect_bubbles_smoke, bottom_bars_smoke
- remaining: no MUME end line is known for unable to quit (ends at next stat); pre-existing main failures on effects_strip_smoke (512 vs 516 width, FIX.2090) and hud_palette_smoke (FIX.2089)
- source: <storage>/reviews-1227/review-status-icons.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
