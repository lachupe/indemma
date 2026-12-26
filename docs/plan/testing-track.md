---
status: current
checked: 2026-12-25
---
# Testing track: the client played through its own window

Goal 14 in [the goals](goals.md). The user, 2026-12-25: "Create a track - testing, write your handover and add roadmap
for the followup topics."

## Topic acceptance

- Every main window and dialog of the client has been opened, used and left in a whole session on the stand-in MUME, at
  1600x900 and at 1280x720, and what broke is fixed or recorded.
- What the stand-in cannot imitate has been seen once on the real MUME with the user at the keyboard.
- A repeatable case is a plan in `tools/play_tests/` or a smoke that guards a rule, not a one-off session.

The tool and its rules: [play tests](../manual/live-play.md). Nobody logs in to mume.org alone.

## Roadmap

A proposed order; the user has not set one. Each step files tickets only for what it finds.

1. **Look at what landed unseen.** Done 2026-12-25 ([handover](testing-handover-1225.md)).
2. **What the first round did not test.** Done 2026-12-25: log off, Keymap, Inn, saving a key binding, a first play;
   Trading (Shop, Guild, Inn, Trophies) and News with real content on the stand-in (FEAT.787, FIX.1731, FIX.1744), plus
   timed powwow `.mov` log replay (FEAT.785, FIX.1743).
3. **The test tool.** Done 2026-12-25: `type` on `TextEdit`/`CodeEdit`, exact `press` matching, open `PopupMenu` item
   pressing (FIX.1745); client lifetime counted from `ready` and `check PLAN --pictures` per-step shots (FIX.1746).
4. **Layout at several screen sizes**, window by window, for clipped or overlapping panels. Done 2026-12-25: audited all
   24 registered windows/dialogs and Shop/Guild/Inn at 1280x720, 1600x900 and 1920x1080; fixed autowrap `AcceptDialog`
   sizing in `WindowPlace.popup()` (FIX.1752: `MapRequestsPage`, `DataProgramDialog`, `RequestPictureDialog`).
5. **Saved plans.** Done 2026-12-26: added repeatable stand-in plans `tools/play_tests/trading.txt` (Inn, Trophies, Shop,
   Guild FIX.1744 & room-change FIX.1731) and `tools/play_tests/news.txt` (News list & reading a post) plus `Tree` text
   reading in `Inspector` (FEAT.795); both verified live via `play_server.py check`.
6. **With the user, on the real MUME** (tell them before and after): the text of score, skills, shop, inn and guild,
   position tracking while walking, and "Let another client connect" to look into their running game.

## Followups outside testing

- FEAT.770: a System tab in the Communications window for the client's own messages. Parked; built only on the user's
  word. Whether the line above the bottom bars stays once the tab exists is open (they asked for it "just for now").
- Open judgement calls, not filed: log off says "No inn here" when the innkeeper does not answer; notices show
  "mapedit request" with 32 hex digits.
- `warm_kinds_smoke` warned `Parameter "material" is null` in FIX.1643's first gate; the cause is not checked.
