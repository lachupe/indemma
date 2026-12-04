---
id: "FEAT.493"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "feat/theme-493-s2"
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

## Answer 2026-12-04 (the palettes offered)

Shown the side-by-side picture and the wizard step (<storage>/fable-1203-review/palettes-side-by-side.png,
wizard-choose-look.png, drawn by make_previews.py there), the user: "Ok, claude and westmarch looks very much similar,
remove claude. make westmarch default offer 3 for selection". So: Westmarch is the default palette; the wizard and
Settings › Appearance offer three, Westmarch, Imladris and Gondor, as cards side by side (the wizard picture is the
reference); "Claude" (today's charcoal) is removed as a choice, and a profile that chose it moves to Westmarch.
Classic is not among the three offered. The frame level stays Ruled by default (Plain, Ruled, Ornate).
This replaces the earlier request to keep "Claude" (2026-12-03: "Just for fun, keep the theme and style "Claude" with
current values").

## Answer 2026-12-04 (ornaments)

The user asked for ornament directions by people: "I'd offer similar direction - elven, dwarven, numenor, may be later
to follow with orcish, troll or just one dark lord, whatever". Shown three styles on the three palettes
(<storage>/fable-1203-review/ornaments.png, drawn by make_ornaments.py), the user: "The ornaments do not fit much i
think. Lets skip them for now". So slice 5 (frames: decoration files, corner pieces, ornate level) is skipped for now;
the palettes' plain frame stays. Asked whether the Ruled level's red first letter and head rule should stay, the user:
"No need for this extras". So there are no frame levels at all (no Plain/Ruled/Ornate choice, no `rubric` initial, no
head rule): windows keep today's frame in each palette's colours, and the wizard's look step offers the three palettes
only.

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
Slice 1 checks: a throwaway probe compared origin/main's HudPalette (presets and theme writer) with UiTheme for both
palettes: 64 tokens and 616 theme items each, 0 differences. assets/ui/hud_theme.tres (the project theme,
project.godot gui/theme/custom, loaded before Hud applies the palette) was stale against main's own writer (67 items)
and is refreshed with tools/hud_theme_bake.gd. tests/hud_palette_smoke.gd passes.

Slice 2 (2026-12-03, branch feat/theme-493-s2): the helpers read the live palette, THEME.md 5.5 slice 2; no visible
change under Claude, more controls follow a switch to Classic. hud_style.gd: panel() and soft_panel() take a token
(or a Color the caller worked out) and an alpha; a token or an edge makes a `HudStyle.TokenBox`, a StyleBoxFlat that
paints itself again at every change of the project theme. label() and help_label() take a token (tint()). tint() on
a Button with a token other than `text` takes the live colour and follows theme_changed (was the default palette's).
soft_button()'s copied grounds (a radius other than ROUND: bare_button, close_button, status_cell) follow the
HudButton variation at every theme change (were fixed at build: the swap found them in some 25 files). ink()'s
fallback and minimap.gd's ink() read the live palette (`UiTheme.live()`, the palette write() last put in the project
theme), not the default. UiTheme's own boxes no longer come from HudStyle. 32 callers changed mechanically (constant
to token in label(), panel(), soft_panel()). Ratchet `fixed_colour_constant` (tests/test_hud_style_contract.py, all of
src/runtime; constant reads, bare reads inside hud_style.gd but the definitions, and default-palette lookups outside
ui_theme.gd and hud_palette.gd): 346 before, 240 after, ceiling 240, 42 files. tests/hud_palette_smoke.gd's swap: the
helpers alone, then the whole HUD with every window, claude -> classic -> claude; known stale files (STALE_KNOWN, for
slice 3): console_panel, discovery_section, door_row, effects_strip (ink() once, no constant), info_bar, stats_bar,
target_bar (ink() once). Left for slice 3: the 240 reads, vital_bar's trough and quick_strip's cells (recoloured or
copied boxes, not mechanical), Color(DIM, a) labels in info_bar.

Slice 3a (2026-12-03, branch feat/theme-493-s3a): hover_card, item_tooltip, thing_card, examine_popup read tokens, not
HudStyle's constants (THEME.md 5.5 slice 3a); no visible change under Claude. HoverCard.add() and ItemTooltip.wrapped()
take a token name (or a Color) for the words; the card lines carry tokens. examine_popup's labels use tint(); the
tooltip's rule follows theme_changed; thing_card's marks use `MARK_TOKEN` (&"text_dim", via tint()) in place of
MARK_COLOUR (thing_card_smoke reads the token's ink). Ratchet `fixed_colour_constant`: 240 before, 180 after, ceiling
180. None of the four files was in STALE_KNOWN. Left: examine_popup's health trough, `HudStyle.DENSE.darkened(0.3)`
(a darkened token: no exact token; not mechanical).

Slice 3b (2026-12-04, branch feat/theme-493-s3b): the last fixed colour constants read tokens, and the known stale HUD
parts follow a palette switch (THEME.md 5.5 slice 3); no visible change under Claude, Classic reaches more parts.
Every `HudStyle.TEXT/DIM/TITLE/WARNING/DANGER/ACCENT/EDGE/DENSE/GROUND/SOFT/FAINT` read in src/runtime (147 lines, 39
files) is `HudStyle.ink(null, &"text"...)` of the token with the same value under Claude (no new token needed); the
four `const` users (shop_window DIMMED, room_details_window DEV_COLOUR, info_bar STATE_COLOUR/THING_STATE_COLOUR, now
`InfoBar.state_colour_of()` / `thing_state_colour()`) became function reads. New `HudStyle.follow(control, names, pick)`:
colours that depend on state, repainted at theme_changed. Stale parts (written without a Godot run, the package was
running): console_panel, discovery_section, info_bar, door_row, target_bar (tint()/follow(); its two fight grounds
repaint in _notification), stats_bar (follow()), effects_strip (queue_redraw at theme change); STALE_KNOWN is empty,
so the first gate's hud_palette_smoke names any part still stale. Ratchets: fixed_colour_constant 180 -> 0
(tests/hud_style_ratchet.json), architecture allowlist hud_colour_const 418 -> {}. Left: `colour_literal` 95 (Color(...)
literals; tokens to add); ink(null) at build in one-shot builders only follows a rebuild.

Slice 4 (2026-12-04, branch wide2/release-train-2): three palettes to choose from, Westmarch by default (the user's
answers of 2026-12-04, ADR 0245). `data/ui/themes/westmarch.json`, `imladris.json`, `gondor.json` (palettes.json's
values, every token; each with a `line` for its card and an `order`); `ornament` and `rubric` are not added (no
ornaments, no frame levels). `claude.json` and `classic.json` deleted. UiTheme.DEFAULT = westmarch; FORMER_NAMES moves
a kept "claude", "classic" or "charcoal" to Westmarch as the settings store's section "hud" restores it (the next save
writes "westmarch"); names() orders by `order` (Westmarch, Imladris, Gondor); UiTheme.line(). HudStyle's and Minimap's
default-palette constants hold Westmarch's values; unit_frame's unused HP/MANA/MOVES_COLOUR deleted (colour_literal
95 -> 91; architecture allowlist unit_frame removed). assets/ui/hud_theme.tres rebaked (tools/hud_theme_bake.gd).
The picker: `LookCards` (src/runtime/hud/look_cards.gd), three cards side by side, each drawn whole: a sample window
in its own palette (Inventory title and ×, a picked row, the three bars, standing/fighting/hasted/hungry, Wear and the
primary Drop), its name and line under it; the chosen card ringed and ticked in the live `focus`; a click, Enter or
Space applies at once. Where: Settings › Appearance (a new tab, second after Graphics, a page: "Palette" heading, a
note, the cards; replaces Interface › HUD palette and its Reset) and the first start's look step (`LookWindow`,
"Choose your look", Continue), shown by StartController.open_start() before the start window when the settings file
keeps no palette (Hud.look_chosen) and the run keeps settings. Facts: ui.look's text and readers (look_cards), the
choice's owner is settings.store (no new row). Tests: test_ui_theme_files (three offered, floors, line/order),
hud_palette_smoke, look_cards_smoke (new), settings_window_smoke and menu_smoke (eight tabs, Settings › Appearance),
window_frame_smoke (look_window in NO_CLOSE), hud_top_band_smoke, hud_smoke (dimmer = less chroma). Left: the
Appearance polish (THEME.md's other rows: ground strength, scale, reading text, hints); a look at the cards on screen.
