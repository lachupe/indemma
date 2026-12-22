---
id: "FEAT.266"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.266 — HUD corner grounds
## Goal and scope

The user, 2026-11-12: "We can make the HUD elements background darker. Gradually more dark and place most important
things closer to the corners." Every HUD block over the world stands on a corner ground (`HudCorners`,
`src/runtime/hud/hud_corners.gd`, through `HudStyle.corner_ground(control, corner, reach_down, alpha, hold, pad, bleed)`,
token `surface_corner`), darkest in its screen corner, running on to the screen's edges there and easing out toward the
scene; the clock moves into the top-right corner with the menu's glyphs left of it. Nothing else moves. The design study:
arch `storage-notes/hud-corners-2026-11-12/REPORT.md` (Fable's proposal, mock-ups, region JSONs).
Links: FIX.453 (state colours, "make them stand out"), FIX.452 (24 px lines; sizes kept), FEAT.236 (no colour literals:
new tokens/alphas only, ratchet down), FIX.455 (no plate through the cells), FIX.300 (nothing darkens the view: the
centre rule), the Fable UI/UX review's T11 (bare text on bright ground).

## Acceptance

- Grounds per block: player frame (0,0) 0.85; room card 0.78 joined to the frame without a seam; log 0.55 only behind
  the written lines (height <= lines + 8); command row + C·R·S·W (0,1) 0.85; lower-right block (1,1) 0.85, 80 px past its
  leftmost word; clock strip (1,0) 0.85; group members flat 0.75; fight / Target-Door pills 0.62 / 0.75 (raised from the approved 0.72 so that `text_dim` holds 4.5:1 in charcoal; decided by Fable and the coordinator, 2026-11-12, per the user's darker-grounds direction).
- Each ground deepens toward its corner; no ground edge inside the screen (seams differ <= 0.08); the scene centre
  (ellipse at 50% / 47%, semi-axes 26% W, 28% H) carries <= 0.08 of ground in all.
- Over flat #c2b28c in both palettes: `text` >= 7 at each 0.78+ anchor, >= 4.5 at the farthest words (log >= 4.5);
  `text_dim` only where it reaches 4.5.
- The room card's ground lives in the ground layer, not in the card's row/text code, so the coming MUME-style text mode
  of the room panel reuses it (Coordinator, 2026-11-12).

## Validation

`tests/hud_corners_smoke.gd` (the rules above, 1280x800 and 1920x1080); `hud_edges_smoke`, `hud_log_clock_smoke`,
`status_line_smoke`, `bottom_bars_smoke`, `hud_targets_smoke`; quick gate. Pictures: arch
`storage-notes/hud-corner-grounds-2026-11-12/` (the study's Market Square fight views, 1280x800 and 1920x1080, day and
night). Live look by the user.

## Decisions and evidence

The user's answers on the study (2026-11-12):
1. Lower right: keep today's order (no reordering of effects / OB·DB·PB / mood / alias / system buttons); only the darker
   ground there.
2. Red chips: no chips. All effects stay coloured words.
3. Room card: yes, ground 0.55 -> 0.78 at its left edge, fading out sooner, joined to the player frame without a seam;
   far "N.orc" labels as `text` with the glance outline.
4. Log ground: yes, 0.55 only behind the written lines (height <= lines + 8).
5. Mode letters: no hiding; all four C·R·S·W stay shown.
6. Clock: yes, into the top-right corner with the menu glyphs left of it.

Decided by Fable, 2026-11-12 (calls the answers did not settle):
- The log's lines stand on the command row in Log mode (RichTextLabel bottom-aligned), so the ground behind them joins
  the command row's ground with no bare gap; the command row's ground rises to the log's strength at its top.
- The room card yields to the centre: inside the ellipse its ground is capped at 0.08 (soft edge outside), and words there
  rely on their glance outline (the contrast check exempts and lists them).
- Each ground holds near-full strength across its block (>= 0.7 of the anchor at the farthest words) and eases out over
  a ~48 px tail (80 px lower right), instead of the study's fractional holds, which left far words on 0.2-0.4.
- The Log background is saved under a new key `log_ground` (the saved 0.30 was the old default, not a choice); 0.55 is
  added to the choices.
- The log (0.55) is checked at >= 4.5 only; no `text_dim` in it.

## Handoff / resume

Updated: 2026-11-12 (CET)
Commit: see branch feat/hud-corner-grounds
Implemented: HudCorners ground layer, extended corner_ground/HudFade (pad, bleed, ground_rect, hold_keeping), clock move,
group/pill alphas, room card far words, docs.
Validation: see the PLEASE LAND entry.
Next action: the user's live look (day, Market Square or any bright ground).
Blockers / unverified: the live look.

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: the HUD corner grounds are a screen look and no HUD capture was taken

Look at: a capture with the HUD on bright ground (day, Market Square): dark corner grounds, clock top right, nothing darkening the centre

Pictures:

## Capture (FEAT.355)

What tools/verify_tickets.py sets up for this ticket's pictures: the HUD corners over a sunny plain and over snow.

Capture room: 4657
Capture set-up: #hud show
Capture set-up: #hud show; #season winter; #weather snow
