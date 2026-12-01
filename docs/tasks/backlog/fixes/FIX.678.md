---
id: "FIX.678"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "ui/settings"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.678 — Settings > Log and Transcript tab shows empty
## Goal and scope

The user, 2026-11-28: "Log and transcript is empty" (Settings window, the Log and Transcript tab).

The tab is a page, not registry rows: `SessionController.setup_log_settings()` hands `LogSettingsDialog` to
`SettingsWindow.add_page(LOG, ...)` and fills it on `tab_shown` (`log_settings.open()` -> `refresh()`: sections Both, Log,
Transcript). The user sees nothing, so one of these breaks: the page is added before the window's tab boxes exist
(`_boxes.get(tab)` null -> add_page returns silently), `tab_shown` is not emitted for a page tab, `open()` returns early when
embedded, or the rows go to a container that is not shown.

## Acceptance

- Opening Settings > Log and Transcript (from the menu and from the prompt line's gear) shows its rows: text size,
  backgrounds, scrollback, timestamps, the Log's groups, the transcript's rows, the rules buttons.
- A test fails on today's main and passes after.

## Validation

A hud/menu smoke that opens the tab and counts its rows; plain quick_gate; one off-screen picture of the tab.

## Decisions and evidence

Code read 2026-11-28 at origin/main 68d930301 (paths above); not yet reproduced.

## Handoff / resume

Updated: 2026-11-28 Europe/Berlin
Commit: fix/678-log-tab
Implemented: the cause was the page's own ScrollContainer: a scrolling one asks for 0 px of height, and inside the Settings tab's
ScrollContainer (whose box does not expand vertically) the page got exactly that, so the tab looked empty. embed() now turns the
page's scrolling off (the tab scrolls). menu_smoke checks the page's and the rows' height.
Validation: menu_smoke on arch: main FAIL (page (717, 0)), fix PASS; quick_gate at landing.
Next action: none.
Blockers / unverified: the user's look in the game.
