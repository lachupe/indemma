---
id: "FEAT.220"
kind: "feature"
status: "done"
priority: "P2"
area: "ui/layout"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.220 — Layout: the shader-loading screen at the bottom, character creation and selection a little higher
## Goal and scope

Layout: the shader-loading screen moves to the bottom of the window, and character creation and selection move a little
higher.

## Acceptance

- The shader-loading screen sits at the bottom; character creation and selection sit higher than now, nothing overlapping at the usual window sizes.

## Validation

The startup/door smokes; off-screen captures for the gallery (startup before/after, an offline door open and shut).

## Decisions and evidence

The user's wishes, 2026-11-09, via the coordinator. One client-only branch with FEAT.218-220, feat/startup-offline-doors.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: landed on main b4240abe7 and c4cbc3e2c (feat/startup-offline-doors)
Implemented: LoadingPanel.place() stands the shader/loading panel centred along the window's bottom (no longer middle or
beside the profile screen). Character creation (ProfileScreen), the offline list (OfflineScreen) and the online character
select (AccountScreen) go in through Hud.add_popup() then MapGate.lift(panel) (the account screen lifts itself): MapGate.CHARACTER_LIFT = 64 UI units above the
middle. The creation view's fields scroll (FittedScroll (src/runtime/hud/fitted_scroll.gd)) where the window is too short, so it clears the
window's top and the loading panel at 1280 x 800 (it was ~800 tall and overlapped); the buttons stay below the scroll.
Validation: tests/startup_in_game_smoke.gd (layout section at 1280x800 and 1920x1080); the profile, offline, start,
startup-monitor and account smokes pass. Captures in storage/ui-1109/{before,after}/{1280x800,1920x1080}.
Next action: the user's look in play, or a verifier pass
Blockers / unverified: the online character select (AccountScreen) was lifted but not captured; online during login the
transcript (bottom left) and the loading panel (bottom centre) may stand near each other at the smallest size.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: eb1da1a90 (2026-11-09) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-09: c4cbc3e2c (old history, came over with the import aed458f614 of 2026-12-01). The start screen was rebuilt in December, so the place of the online character list needs one fresh check. Open: an independent review and the named check (tests/startup_in_game_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
