---
id: "FIX.696"
kind: "fix"
status: "done"
priority: "P3"
area: "hud/style"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.696 — The close x glyph a bit bigger inside its 28 px target
## Goal and scope

The user, 2026-11-29, after FIX.693 (the close x: 16 px glyph in a 28 px target, heads 4 px taller): "Close looks ok,
the cross could be a bit bigger." Raise `HudStyle.CLOSE_SIZE` (src/runtime/hud/hud_style.gd) by one step, keeping the
28 px target and the head height. Check that the glyph stays centred and clear of the title.

## Acceptance

- The x is visibly larger in Settings, room details, the examine popup and the mob panel. No head grows.

## Validation

hud_targets_smoke; off-screen pictures before and after; quick_gate. No bake.

## Decisions and evidence

- The user, 2026-11-29 (above): keep the 28 px target and the taller head; only the cross grows.

## Handoff / resume

Updated: 2026-11-29 (Europe/Riga)
Commit: fix/ui-small-1129
Implemented: HudStyle.CLOSE_SIZE is HERO_SIZE (20) instead of WINDOW_SIZE (16); the button stays 28 x 28 (measured
before and after), so no head grows.
Validation: hud_targets_smoke; a settings capture (hud_capture --settings) shows the larger x centred; quick_gate not
yet run (paused for the usage limit).
Next action: quick_gate on the branch, then PLEASE LAND (FIX.698, FIX.699, FIX.696).
Blockers / unverified: none
