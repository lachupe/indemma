# 0594 — The high view does not go out by itself
Status: accepted
Date: 2026-12-22   Decided by: the user
Tags: camera, ui, settings   Tickets: FEAT.726, FIX.1422

## Evidence
- The user, 2026-12-22 (`FEAT.726`): "high view. Actually third person is way better in exactly handling of the moving or running camera. Somehow I am never satisfied with the height. ... It zooms out too much. Do we have a setting for that? In the global menu?"
- The user, 2026-12-22, asked for the default of the new setting: "Two heights".
- Fable review, 2026-12-29 (`FEAT.726`): confirmed `Two heights` default, `Escape`/`Reset view` keeping the resting height with a separate `Reset heights` action, and `Frame the route` clearing saved moving height.

## Context
`TravelZoom` used to frame the rooms covered over the last 4 s up to size 68.6 (3.3× the default 21) on every fast run in the high view, regardless of the player's own zoom. Even after `FIX.1422` stopped the wheel from being undone, the camera still zoomed far out on its own until manually overridden each session, and `Escape` / `Reset view` erased tuned heights back to 21.

## Decision
1. **Settings > Camera & View > Moving camera in the high view** offers four choices, defaulting to **Two heights** (`heights`):
   - **Two heights** (`heights`, default): remembers one height for resting and one for moving. Until the player turns the wheel while moving, running or walking does not change the height at all. A wheel turn while moving (including within a 500 ms grace window after stopping) sets only the moving height (which may be nearer or further than the resting height, never below `OrbitRig.CLOSEST`); a wheel turn at rest sets only the resting height. Both heights and the choice persist per character, and the view stays centered on the character.
   - **One height** (`one`): the camera never changes height by itself; the wheel sets the single height.
   - **Out a little** (`little`): eases out to `1.25×` the resting height while moving (capped by place/rock bounds without shrinking below resting), staying centered on the character.
   - **Frame the route** (`route`): preserves the prior route-framing behavior and clears any saved `Two heights` moving height. Changed 2026-12-29 (`FIX.2355`, on `fix/walk-zoom-2355-1229`), after the user's later report (`MAPEDIT.1686`): "Also the camera still sometimes zooms out too far and too fast". By itself it frames no further than 45 (`TravelZoom.MAX_SIZE`; was 68.6), and in every moving view the pace changes the size by at most 30 a second, out and back (`TravelZoom.SIZE_SPEED`). 45 and 30 are the builder's numbers, not the user's; a height set with the wheel or in the settings is unchanged.
2. **Escape and Reset view** return the high view to the player's resting height without erasing the tuned resting or moving height. **Reset heights** (`Settings > Camera & View > Reset heights` / `#view moving reset`) restores both heights to the framing preset.
3. **Near-zoom follow**: `OrbitRig` tightens follow response smoothly from `12.0` (at size ≥ 36) to `22.0` (at size ≤ 21) so the figure stays well inside the frame during fast movement at near heights.

## Why
Automatic 3.3× zoom-out fought player intent and hid the room during fast movement. Starting with one fixed height until the player scrolls while moving requires nothing to learn for new players while letting experienced players set either a closer or wider running height.

## Consequences
- `TravelZoom.high_mode` defaults to `HIGH_HEIGHTS` (`&"heights"`); third person (`most_size < INF`) keeps its own `Walking camera in third person` setting unchanged.
- `camera.moving_size` in `docs/contracts/facts.json` is owned by `src/runtime/world/travel_zoom.gd:wanted`.
- Refines `ADR 0381` (left drag pans; reset restores following and returns to the resting height rather than discarding tuned heights).

## Sources
- `FEAT.726`, `FIX.1422`, `FEAT.309`
- `src/runtime/world/travel_zoom.gd`, `src/runtime/app/camera_controller.gd`, `src/runtime/world/camera_rig.gd`
