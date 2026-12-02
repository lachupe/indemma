---
id: "FIX.759"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "UI Fixes (arch)"
stage: "user"
stage_note: "verified 2026-12-02: keeper_card_smoke passes on main (164 checks), fix/busy-before-gate landed (UI Fixes)"
proven: "2ee3a12a30ec 2026-12-02 auto_gate_smoke,keeper_card_smoke,trade_windows_smoke"
---

# FIX.759 — keeper_card_smoke red on main: a click while a trade runs says 'the room is not quiet (trade running)' instead of naming what MMapper is finishing
## Goal and scope

tests/keeper_card_smoke.gd fails on main 8aab442da at one check: "a click on his row while another request runs asks
nothing; the dim line says why". While the trophies are being asked for, a click on the innkeeper's row says "Not now:
the room is not quiet (trade running)." instead of "Waiting for MMapper to finish the trophies." First bad commit:
99de4ca04 (FIX.714), found by reading, not by a bisect run: TradeState.request() checks the session's quiet gate before
busy(), and the gate's reason for a running trade is only "trade running". Found by the UI Fixes session while
running the inn's smokes for FEAT.435 (2026-12-01).

## Acceptance

- A request refused because MMapper still runs another names that request ("Waiting for MMapper to finish ...").
- The quiet gate still holds automatic requests when nothing of MMapper's runs (FIX.714; auto_gate_smoke).

## Validation

keeper_card_smoke, auto_gate_smoke, trade_windows_smoke; quick_gate.

## Decisions and evidence

- UI Fixes (arch), 2026-12-01, the user away: the product changes, not the test. Both checks refuse; busy() is the
  nearer and more exact reason for the player, so it is asked first.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: branch fix/busy-before-gate
Implemented: TradeState.request() asks busy() before the quiet gate
Validation: see the hand-over line
Next action: land, NO BAKE
Blockers / unverified: the first bad commit is from reading the diff, not a bisect run
