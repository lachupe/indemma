---
id: "FIX.2088"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Window audit"
verification: {"scenario": "A smoke opens every window by its real route and checks Escape, drag, and the place after a restart"}
topic_plan: "self"
fast_check: "window_escape_smoke, window_move_resize_smoke"
deep_check: "landing gate"
implementers: ["Window audit", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "fix/window-audit-1227"
worktree: "mume3d-window-audit"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "Window audit", "machine": "archalpha", "worktree": "mume3d-window-audit", "branch": "fix/window-audit-1227", "started": "2026-12-27T14:07:25Z"}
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
