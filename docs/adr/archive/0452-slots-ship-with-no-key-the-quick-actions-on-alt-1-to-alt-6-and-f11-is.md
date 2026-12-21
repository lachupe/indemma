# 0452 — Slots ship with no key, the quick actions on Alt+1 to Alt+6, and F11 is the user's own
Status: superseded by 0483
Date: 2026-12-21   Decided by: the user
Tags: input, hud, ui   Tickets: FIX.1397, FEAT.370   Amends: HUD v1 round 3 (F1 to F12 on the twelve cells)

## The user's words
> "Remove F11 bind, make it MINE only. I.e. my core config, not something deployed. Players have the report button."

> "actually unbind default keys from slots. Only say that they ARE bindable. And that aliases and some commands may be placed in."

> "We also need default bindings for the quick actions. I would propose modifier for the actions and keys. I think we have a key for that. The bar should make it clear, which keys that are. a bit"

Asked whether Alt+1 to Alt+6 press the quick action buttons, each action keeping its number while the bar changes:
> "on 7 - sounds like a good default, yes"

## Decision
- No shipped binding presses an action bar slot (`#slot N`); the guide and docs say the slots are bindable.
- No shipped binding files a bug report. F11 does so in the user's own core.txt only.
- Alt+1 to Alt+6 ship as `#quick 1` to `#quick 6`. A button keeps its number while it stands and shows its key.
- The class starters' F2 to F4 attacks and F1, F5 to F8 (FIX.1278) stay.

## Consequences
- A number taken over from another button rests one second (this session's choice, against a press meant for the old one).
- Flee, on the same bar, keeps Space, F and keypad 0 and has no number.

## Sources
data/config/system/keys.txt; src/runtime/hud/quick_buttons.gd; tests/test_default_bindings.py, tests/quick_buttons_smoke.gd.
