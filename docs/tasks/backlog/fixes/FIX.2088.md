---
id: "FIX.2088"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A smoke opens every window by its real route and checks Escape, drag, and the place after a restart"}
topic_plan: "self"
fast_check: "window_escape_smoke, window_move_resize_smoke"
deep_check: "landing gate"
implementers: ["Window audit", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "475ba8119962 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "4e47b80c5dcb", "verdict": "land", "check": ["window_escape_smoke", "window_move_resize_smoke", "comms_window_move_smoke", "mob_panel_smoke"], "remaining": "Pre-existing test_hud_window_rules.py test_no_window_centres_on_the_screen fails on closing_panel.gd:30 (FIX.1959); optional 1-line ADR 0491 note that dragged windows other than MobPanel may cover bottom bars", "source": "<storage>/reviews-1227/review-window-audit-2088-4e47.md", "held_by": ["Reviews (Antigravity)"], "answers": "4e47b80c5d tests Escape on CommsDrawer (comms_window_move_smoke), tests MobPanel corner grip and bounds (window_escape_smoke), uses Hud.window_left() for every framed window/native dialog and ABOVE_BARS for MobPanel (freeing old slot when kept), adds WINDOW_CALLS ratchet in test_hud_window_rules.py, and persists native dialog places; rented 10/10 pass", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "475ba8119962 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2088 — Every window and dialog: Escape closes it, the mouse moves it, its place is kept between starts
## Goal and scope

Request (the user, 2026-12-27): "Did someone review all dialogs escape working and movability by mouse? Memory for dialogs from start to start?"
Outcome: one table of every window, card and dialog, each with Escape, moving, resizing and kept place shown to work, or a reason why not; the gaps are cured.

## Acceptance

- A smoke opens every registered window and every dialog made later in the run (News, Communications, Field Intel, Inventory, Skills, Trophies, Settings, Group, Keymap, documents and others) by its real route and checks: Escape closes it, its head drags it, place and size come back after a restart.
- A window left out is named in the smoke with its reason (cards tied to a point, the first screen of a run, a pinned Communications).
- A new window that misses one of these fails the smoke by itself.

## Validation

window_escape_smoke and window_move_resize_smoke, widened.

## Decisions and evidence

FEAT.684 gave every popup moving, resizing and a kept place (one owner, WindowFrame); FEAT.431 gave Escape (DialogStack). Their smokes cover only a sample: window_escape_smoke looks at the windows taken in at the start, and that they joined, not that Escape closes them; window_move_resize_smoke drags a probe window. So Field Intel (FIX.2062) and Communications (FIX.2072) were missed and the user found both on 2026-12-27.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: worker on fix/window-audit-1227, from the joint branch integration/client-fixes-1227
Blockers / unverified: none

## Independent review 2026-12-27 · 84e8f34430fa · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 84e8f34430fa
- verdict: hold
- check: window_escape_smoke, window_move_resize_smoke, comms_window_move_smoke
- remaining: 1) Neither comms_window_move_smoke nor window_escape_smoke tests Escape on CommsDrawer (LEFT_OUT and window-audit.md claim both do); also mob panel resize-grip test wording in window-audit.md. 2) WindowFrame.bounds_of() only checks room_panel_rect().end.x, so a kept MobPanel can cover Avatar/Log/bottom bars (ADR 0491 rule 1); decide or clamp. 3) Completeness scan misses lazily-created unregistered windows and native AcceptDialog/FileDialog.
- source: <storage>/reviews-1227/review-window-audit-2088.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · 4e47b80c5dcb · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 4e47b80c5dcb
- verdict: land
- check: window_escape_smoke, window_move_resize_smoke, comms_window_move_smoke, mob_panel_smoke
- remaining: Pre-existing test_hud_window_rules.py test_no_window_centres_on_the_screen fails on closing_panel.gd:30 (FIX.1959); optional 1-line ADR 0491 note that dragged windows other than MobPanel may cover bottom bars
- source: <storage>/reviews-1227/review-window-audit-2088-4e47.md
- held_by: Reviews (Antigravity)
- answers: 4e47b80c5d tests Escape on CommsDrawer (comms_window_move_smoke), tests MobPanel corner grip and bounds (window_escape_smoke), uses Hud.window_left() for every framed window/native dialog and ABOVE_BARS for MobPanel (freeing old slot when kept), adds WINDOW_CALLS ratchet in test_hud_window_rules.py, and persists native dialog places; rented 10/10 pass
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
