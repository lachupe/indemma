# 0245 — Three palettes are offered, Westmarch by default; no ornaments or frame levels
Status: accepted
Date: 2026-12-04   Decided by: the user (via the Release build session)
Tags: ui, hud, art   Tickets: FEAT.493

## The user's words
> Ok, claude and westmarch looks very much similar, remove claude. make westmarch default offer 3 for selection

> The ornaments do not fit much i think. Lets skip them for now

> No need for this extras

(The last answered whether the Ruled level's red first letter and head rule should stay.)

## Context
Fable's theme review (FEAT.493, THEME.md in the session's storage) proposed three Tolkien palettes (Westmarch, Imladris,
Gondor), three frame levels (Plain, Ruled, Ornate) with ornaments, and on 2026-12-03 the user asked to keep today's
palette as "Claude" beside them. Shown the palettes side by side, the wizard step and three ornament styles, the user
answered as above.

## Decision
- The interface offers three palettes, Westmarch, Imladris and Gondor, as cards side by side (a sample window in the
  palette, its name and its line), in the first start's look step and on Settings › Appearance; a click applies at once.
- Westmarch is the default. "Claude" (the charcoal look of before) and "Classic" are not offered; a kept choice of
  either moves to Westmarch.
- No ornaments, no rubric initial, no head rule and no frame levels: windows keep today's frame, in each palette's
  colours. Every offered palette meets the contrast and colour-blind floors of data/ui/tokens.json.

## Why
Claude and Westmarch look nearly the same; the ornaments did not fit; the Ruled extras were not wanted.

## Consequences
Supersedes the 2026-12-03 request to keep "Claude" (recorded in FEAT.493 only). THEME.md's slice 5 (frames) is
skipped for now. The palette list is the theme files (data/ui/themes/), so a later palette is a data file.

## Sources
FEAT.493 ("Answer 2026-12-04" sections); src/runtime/hud/ui_theme.gd, src/runtime/hud/look_cards.gd.
