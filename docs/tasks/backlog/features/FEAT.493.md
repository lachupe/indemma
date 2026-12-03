---
id: "FEAT.493"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "feat/theme-493-s1"
---

# FEAT.493 — Theme: one Look owner; three Tolkien palettes and three frame levels, each user's choice
## Goal and scope

The user, 2026-12-03, on Fable's theme review (`<storage>/fable-1203-review/THEME.md`, `palettes.html`, `palettes.json`):
> And start an additional fable review of the currently selected theme, centralize the settings btw Colour selection,
> hints selection etc ... I like current colors, but i think they are well known AI colours. Is there something like
> tolkien palette? Something that would loook good together with our map style and still make a good UI?
> And also, may be we need some dialogs and window decorations?
> Yes, please. Make sure whatever we come up with is centralized, configurable and easy to change later. At the
> moment it is likely spead all over the place.
> Can we do all 3 palettes and ornaments and offer them each user?
> One in the first start wizard, one in settings
> Just for fun, keep the theme and style "Claude" with current values

All three palettes (Westmarch, Imladris, Gondor) and all three frame levels (Plain, Ruled, Ornate) ship, and a
fourth palette, "Claude", which keeps today's values as they are (the user: "Just for fun"). Each user
picks a palette and a frame level, separately: first in the first-start wizard, later in Settings › Appearance. The choice is stored per user and persists. One
Look owner decides every colour, font role and frame: no colour literal or palette constant outside it. THEME.md's
census and nine-slice migration slices give the build order. Today's palette is captured as "Claude" before the first slice moves anything.

Fact and owner: new: `ui.look` (the palette, the frame level and the roles every window reads), one owner, the Look
module (THEME.md); every other writer is deleted or calls it.

## Acceptance

- The first-start wizard has a step for the palette and the frame level, previewed; Westmarch and Ruled preselected.
- Settings › Appearance lists the three palettes and the three frame levels, each with a preview; a choice applies at
  once to every window, the HUD and the hints, and persists for the user.
- "Claude" draws every window exactly as today's build does (captured before and after).
- Westmarch, Imladris and Gondor each meet THEME.md's contrast checks: text and danger at least 4.5:1 and the outline at least 3:1 on its
  grounds, with warning and danger told apart under deutan.
- No colour literal and no palette constant outside the Look owner (a contract test, ratchet to 0).

## Validation

A contract test for the owner and the literals ratchet; per-palette contrast checks; capture sets of the windows in each
palette × frame level for the user's look.

## Decisions and evidence

- 2026-12-03, the user: all three palettes and all three frame levels, each user's choice, offered in the first-start
  wizard and in Settings (quoted above). The wizard preselects Fable's recommendation, Westmarch and Ruled; the user
  chooses there anyway. A fourth palette, "Claude", keeps today's values (the user, same day); it is exempt from the
  contrast checks, since its values are fixed as they are.
- Fable's review: `<storage>/fable-1203-review/THEME.md` (census: 305 const reads in 52 files, 108 colour literals).
- Order (the Coordinator, relaying the user): UI and HUD work one item at a time, after the UI package (FEAT.475) lands.

## Handoff / resume

Updated: 2026-12-03 (CET)
Commit: none yet
Implemented: nothing yet; ticket filed.
Validation: none
Next action: after FEAT.475 lands, slice 1 of THEME.md's migration (the Look owner and the census ratchet).
Blockers / unverified: none

Slice 1 (2026-12-03, branch feat/theme-493-s1): theme files and loader, THEME.md 5.5 slice 1; no visible change but the
menu's name of today's palette, now "Claude". `data/ui/tokens.json` (every token, what it colours, the contrast floors
of THEME.md 5.4 and their grounds, the colour-blind pairs), `data/ui/metrics.json` (type scale, gaps, radii, hits, rows,
pads, as hud_style.gd holds them), `data/ui/themes/claude.json` (the former preset "charcoal", label "Claude",
`exempt_floors: true`) and `classic.json` (also exempt: historical), value for value the presets' literals.
`UiTheme` (src/runtime/hud/ui_theme.gd) reads `res://data/ui/themes/*.json` then `user://themes/*.json` (a user file
that fails the schema is skipped; Hud writes one Log line each), resolves `extends`, and is the one writer of the Godot
Theme (HudPalette's write and base-control code moved in, pads and radii from metrics.json). HudPalette keeps the
chosen palette, overrides and settings; a kept "charcoal" finds "claude". `hud_palette_presets.gd` deleted.
Facts row `ui.look`. Tests: tests/test_ui_theme_files.py (schema, extends, floors for non-exempt files, floors bite on
synthetic palettes), tests/hud_palette_smoke.gd (each file's colours reach the HUD exactly; Claude's tokens equal the
baked hud_theme.tres; metrics.json equals HudStyle's constants). Left for slice 2: HudStyle's fixed colour constants
and `tint()`'s default-palette colour on a Button; for slice 4: the three new palettes, `ornament`/`rubric`, the
"look" section of the settings store.
Slice 1 state (WIP commit): Python checks pass (test_ui_theme_files, test_hud_style_contract with colour_literal
96 -> 95, test_fact_owners, facts.py check); the theme files equal origin/main's preset literals, 128 of 128.
Not yet run: tests/hud_palette_smoke.gd in its final form (its first run failed only on a check against the baked
hud_theme.tres, since removed: that .tres is stale against main's own writer, 67 items), a probe of origin/main's
writer against UiTheme.write() for both palettes (stopped by the test machine's low memory), and quick_gate.

