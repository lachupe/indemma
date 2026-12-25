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

1. **Look at what landed unseen.** The line above the bottom bars and the client's messages in the Log (FIX.1643), the
   guild window opened right after Info (FIX.1645), the room header after a reconnect (FIX.1647), the key names at
   1280x720 (FIX.1648). Stand-in session, few pictures. Long messages on the line at 1280x720 are the open risk.
2. **What the first round did not test.** Completing a log off, Keymap, News, Trading, Inn, saving a key binding through
   the dialog, then reopening it.
3. **The test tool.** `type` fills one-line fields only; `press Info` presses "Room info settings"; menu items cannot be
   pressed by name; `check windows --pictures` saves none; a client lives 15 minutes including the world load.
4. **Layout at several screen sizes**, window by window, for clipped or overlapping panels.
5. **Saved plans.** Turn the sessions of steps 1 and 2 worth repeating into `tools/play_tests/` files.
6. **With the user, on the real MUME** (tell them before and after): the text of score, skills, shop, inn and guild,
   position tracking while walking, and "Let another client connect" to look into their running game.

## Followups outside testing

- FEAT.770: a System tab in the Communications window for the client's own messages. Parked; built only on the user's
  word. Whether the line above the bottom bars stays once the tab exists is open (they asked for it "just for now").
- Open judgement calls, not filed: log off says "No inn here" when the innkeeper does not answer; notices show
  "mapedit request" with 32 hex digits.
- `warm_kinds_smoke` warned `Parameter "material" is null` in FIX.1643's first gate; the cause is not checked.
