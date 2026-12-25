---
id: "FEAT.574"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.574 — HUD colour literals to tokens: the 76 Color(...) left in src/runtime/hud (FEAT.493's last acceptance line)
## Goal and scope

FEAT.493's last acceptance line, split off when its palettes landed (2026-12-09): "No colour literal and no palette
constant outside the Look owner (a contract test, ratchet to 0)". The palette constants are gone; 76 `Color(<number>`
literals are left in src/runtime/hud outside ui_theme.gd and hud_style.gd (`python3 tests/test_hud_style_contract.py
--counts` names each file). Each becomes a token of data/ui/tokens.json with a value in every theme file, or a colour
worked out from a token, so that Imladris and Gondor reach it.

Fact and owner: `ui.look`, src/runtime/hud/ui_theme.gd:write.

## Acceptance

- `colour_literal` in tests/hud_style_ratchet.json is 0.
- Under each of the three palettes no HUD part shows a colour that is no token of that palette.

## Validation

tests/test_hud_style_contract.py; tests/hud_palette_smoke.gd (the swap).

## Decisions and evidence

- Split from FEAT.493 by Fable, 2026-12-09: the user's ask was the three palettes; the literals are rims, shadows and
  tints the palettes do not differ in today, so they change no picture and wait as their own ticket.

## Handoff / resume

Updated: 2026-12-09 (CET)
Commit: none yet
Implemented: nothing yet; ticket filed.
Validation: none
Next action: list the 76 by kind (rims and shadows, tints, fixed game colours) and name the tokens.
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
