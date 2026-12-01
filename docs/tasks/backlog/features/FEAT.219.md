---
id: "FEAT.219"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "ui/startup"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 495f31b52 (2026-11-09) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.219 — Startup: the map is not drawn until the character is in (offline character selection or online login); online the transcript shows during login
## Goal and scope

Startup: the map is not drawn until the character is in, by offline character selection or online login. Online, the
transcript shows during login, because the login prompts need it; the map stays hidden until the game says the character is
in.

## Acceptance

- Before the character is in, no map is drawn (offline and online); online the transcript is shown for the login prompts.
- When the character is in (offline: selected; online: the game's own sign), the map appears.
- A smoke on the startup states.

## Validation

The startup/door smokes; off-screen captures for the gallery (startup before/after, an offline door open and shut).

## Decisions and evidence

The user's wishes, 2026-11-09, via the coordinator. One client-only branch with FEAT.218-220, feat/startup-offline-doors.

## Handoff / resume

Updated: 2026-11-09 CET (feat/219-no-ui-before-in)
No UI before in: MapGate.refresh() is the one rule (HudLayer, the new log_layer, clock, minimap option); the per-panel
checks in hud.gd (fight_row, game_clock) are deleted. The transcript and its borders moved to Hud.log_layer, beside base.
Settings, profile windows and the loading status stand on other layers, untouched. Pictures: storage/captures/feat219-ui/.
Commit: landed on main b4240abe7 and c4cbc3e2c (feat/startup-offline-doors)
Implemented: one state, StartController.in_game, drives MapGate.set_in_game(): the world's view is veiled (MapGate.veil, a
CanvasLayer under every HUD layer; the 3D keeps loading behind it, nothing is skipped), the minimap, compass and game
clock stand down (MapGate.apply_minimap_option() holds the Discovery minimap option and the state together). Offline: false
while the start window and the list of profiles stand, true when a profile is played or made (play_profile_offline(),
on_offline_profile_made()). Online: false while connecting and at MUME's login or account menu, true when MMapper's
Session.State says `game` "playing" and MUME is up (SessionState.playing, in on_session_state()); online and not yet in,
the transcript is held up (MapGate.transcript_for_login). The start window coming back (back_to_start()) veils again. Runs
with no start window are in from the start. tests/startup_in_game_smoke.gd; tools/startup_states_capture.gd.
Validation: startup_in_game_smoke and the touched smokes pass; quick_gate PASSED in 89 s; handover_check ok at 495f31b52.
Next action: the user's look in play, or a verifier pass
Blockers / unverified: the online login itself was not run (no MUME); the states are driven by synthetic Session.State.
