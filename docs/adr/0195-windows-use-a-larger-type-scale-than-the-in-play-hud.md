# 0195 — Windows use a larger type scale than the in-play HUD
Status: accepted; numbers superseded by 0224 (the split stands)
Date: 2026-11-30   Decided by: the user
Tags: ui, hud   Tickets: FEAT.431

## The user's words
Asked where the dialogs review's larger sizes (titles 18, body 14, controls 13, metadata 12, 28–32 px targets) should
apply, against today's 16 / 12 / 11 / 10 and 24 px and the standing rule that screen text stays small and restrained,
the user chose "Windows only": dialogs and windows take the larger scale; the in-play HUD (room info, bars, log,
action bar) keeps its small text.

## Context
FEAT.431 (the dialogs review of 2026-11-30, page 2, "Type and targets") asks for one type scale at 100 %: 18 title,
14 body, 13 controls, 12 metadata, 28–32 px click targets. docs/current/ui-style.md (FEAT.235) set 16 / 14 / 12 / 11 /
10 and a 24 px floor for the whole UI, and the in-play screen text follows game conventions: small and restrained.

## Decision
- Every window and dialog (taken in by Hud.add_popup(), the sheet, a Godot Window popped up by WindowPlace.popup())
  uses the windows' scale: 18 titles, 14 reading text, 13 controls, 12 metadata; pressable controls at least 28 px tall
  (HudStyle.WINDOW_*).
- The in-play HUD keeps HudStyle's sizes: TINY 10, SMALL 11, BODY 12, TITLE 14, and the 24 px floor.
- One place applies it: HudStyle.window_type(), called when a window is placed, maps each HUD size in a window to its
  window size (HudStyle.WINDOW_TYPE). Window code keeps naming the HUD's sizes.

## Why
The user's: windows are read and worked in, the in-play HUD is glanced at beside the 3D view.

## Consequences
- docs/current/ui-style.md, "Type", has the two scales.
- Windows grow; tests/window_fit_smoke.gd holds them on the screen and beside the room panel (FIX.739, ADR 0194).

## Sources
FEAT.431; the dialogs review (docs/reviews/mume3d-dialogs-ux-review.pdf, page 2); the user, 2026-11-30, in the UI fixes
session.
