---
id: "PERF.92"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.92 — The other HUD pieces repaint on change through HudInputs: no HUD _process but HudInputs
## Goal and scope

FIX.993 made the HUD's rule one mechanism: HudInputs (src/runtime/hud/hud_inputs.gd) marks a piece dirty from its inputs'
signals and the few O(1) facts without one, and the piece repaints at most once a frame, only when dirty (the user,
2026-12-10: "Shall we build sort of dirty flags?"). The action buttons and the fight line moved onto it. Every other piece
of src/runtime/hud/ that still has its own `_process` moves onto it too, each piece's `known` line in the facts row
`hud.repaint` deleted as it goes, until no HUD file but hud_inputs.gd has a `_process`.

Fact and owner: hud.repaint, owner src/runtime/hud/hud_inputs.gd

## Acceptance

- The `known` list of hud.repaint's forbid is empty; nothing on the HUD changes in look or behaviour.

## Validation

tests/hud_on_change_smoke.gd extended to each piece moved; quick_gate; a laptop-preset tour with no hud.* owner but
hud.inputs-style scopes.

## Decisions and evidence

Filed by the FIX.993 worker 2026-12-10. Their costs were each under 0.15 ms a long frame in the archalpha laptop tour,
so they were left for this ticket. FIX.993 also moved the Log's per-frame poll (src/runtime/features/console_panel.gd)
onto HudInputs and put that file under the same forbid.

Before figures (PERF.88-main2 laptop tour, 311 long frames, ms per long frame): character_sheet 0.14, hud_corners 0.12,
system_buttons 0.115, stats_bar 0.074, frame_stats 0.055, ground_loot 0.048, every other piece under 0.035. Most of them
are timed polls over a value that has no signal (MenuRegistry entries' is_enabled(), the sheet's ages, the blocks' rects
for the corners): moving one means giving its source a signal or a revision first, then following it. FIX.993's fake
feed (headless, the whole HUD in a fight) adds: smart_panel 0.3 ms idle and 0.7 under a feed, order_bar 0.1, and
hud_corners' poll growing with the Log's text (0.03 ms empty, 0.3-0.9 ms after a burst): those first.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: move the pieces in hud.repaint's known list onto HudInputs, cheapest first
Blockers / unverified: none

## Runtime CPU audit 2027-01-02

Static runtime CPU audit (docs/plan/runtime-cpu-track.md) ranked top HUD/audio/closed-window hot spots for this ticket: (1) HudCorners._process + InfoBar.words_rect() runs TextServer font.get_string_size and 6 RichTextLabel content queries across 21 controls every frame; (2) Hud.step_room() calls fit_description() and wanted_height() before checking settlement, while InfoBar._process scans wrap_cover() and allocates selection/target arrays every frame; (3) SmartPanel._process formats the entire nested context() Dictionary via '%s' every frame and embeds int(now()*2.0), busting its cache every 0.5 s; (4) OrderBar._process evaluates ActionModel.state_of every frame even with zero followers; (5) DoorRow._process runs guards_here() (10xN_mobs substring checks) while hidden and calls offer_quick() even on cache hit; (6) OwnCard watches camera_transform on an always-on HudInputs, rebuilding on every camera move while closed; (7) FrameStats._process shifts 1,200-2,400 Vector2s via pop_front() every frame before checking if not visible; (8) StatsBar.measure() runs ~55 TextServer measurements 4x/s; (9) GroupFrames and CharacterEffects allocate StyleBoxFlat inside _draw(); (10) closed InventoryWindow runs uncached O(N^2) GroupState.whose_figure on every ally HP tick; plus idle audio loops (RoomAcoustics writing AudioServer every frame after convergence, StepSounds allocating 5 containers/frame at rest, PointSounds & BedPlayer running duplicate 2-ring BFS every 0.5 s).
