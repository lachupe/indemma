# 0301 — The interface offers three palettes, Westmarch the default; no ornaments and no frame levels
Status: accepted; "no ornaments" superseded by 0342
Date: 2026-12-09   Decided by: the user (the details marked so by Fable)
Tags: hud, palette, theme, settings, guide   Tickets: FEAT.493, FEAT.442

## The user's words
> Ok, claude and westmarch looks very much similar, remove claude. make westmarch default offer 3 for selection

> The ornaments do not fit much i think. Lets skip them for now

> No need for this extras

(2026-12-04, on the side-by-side picture, the wizard step and the ornament sheet of Fable's theme review.) Earlier,
2026-12-03: "Can we do all 3 palettes and ornaments and offer them each user?" and "One in the first start wizard,
one in settings".

## Context
FEAT.493's first slices made the look data (theme files, one writer of the Godot Theme) and moved every HUD part to
tokens. The game still offered "Claude" (the old charcoal) and "Classic (cool grey)"; the three palettes of the review
existed only as a design file.

## Decision
- The palettes are Westmarch, Imladris and Gondor, in that order, files in `data/ui/themes/`. Westmarch is the default.
  Each meets the contrast and colour-blind floors of `data/ui/tokens.json`; none is exempt.
- "Claude" is removed. A kept choice of it, or of the older "charcoal", reads as Westmarch.
- A palette is chosen from preview cards side by side, each a small window drawn in that palette's own colours with
  its name and a line under it: on the newcomer guide's page "Inks for the windows" (the first-start wizard) and in
  Settings. The choice applies at once and is kept with the user's settings.
- No ornaments, no frame levels (Plain, Ruled, Ornate), no red initial and no head rule: windows keep their frame in
  each palette's colours.

Fable's, while building (2026-12-09):
- "Classic (cool grey)" is removed with "Claude" (the user's answer names three for selection and the ticket says
  Classic is not among them); a kept choice of it reads as Westmarch.
- In Settings the cards stand under a new heading "Appearance" at the top of Interface, as the row "Palette"; no
  eighth category was added to the rail.
- The guide's page shows the cards in place of its picture, in the slide show too (there they cannot be pressed).
- The copies of the old default's colours in code (HudStyle's, Minimap's and UnitFrame's colour constants) are
  deleted; tests read the live tokens.
- The minimap's mapper inks (exit kinds, marks, room tints) are the same in all three palettes.

## Why
The user: Claude and Westmarch look alike; the ornaments did not fit.

## Consequences
The default look of a fresh install changes from the charcoal to Westmarch. `assets/ui/hud_theme.tres` is baked from
Westmarch. A user palette in `user://themes` still loads after the three. Ornaments may come back as their own ticket.

## Sources
FEAT.493 ("Answer 2026-12-04", both sections); `<storage>/fable-1203-review/` (THEME.md, palettes.json,
palettes-side-by-side.png, wizard-choose-look.png, ornaments.png).
