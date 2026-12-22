# 0341 — Ship three OFL fonts for the interface: Spectral, Fira Sans and JetBrains Mono
Status: superseded by 0489
Date: 2026-12-12   Decided by: the user
Tags: hud, ui, theme, fonts, assets   Tickets: FEAT.493

## The user's words
> Fonts, my choice
> A role 1 Red book
> B role 2 Fira Sans
> C Role 3 Jetbrains Mono

> For the font, i thought i said we go for Red book font, then fira sans and jetbrains mono.
> all need to be shipped

## Context
`docs/current/ui-style.md` §2.1 previously stated that a bundled sans face was used for the interface, while in practice only DejaVu Sans Mono was bundled (`FEAT.238`) and all non-monospace controls fell back to Godot's built-in default Open Sans. Visual font specimens were reviewed side by side with the user on 2026-12-12.

## Decision
- Indemma bundles and ships three SIL OFL-1.1 font families under `assets/fonts/` (with full licence texts and `data/asset-provenance.json` entries):
  1. **Role 1 (Titles, room names, window headers):** **Spectral** (`Spectral-SemiBold.ttf`, `Spectral-Bold.ttf`, "Red Book"), assigned to `HudTitle` and `Window` title fonts in `UiTheme`.
  2. **Role 2 (UI, HUD controls, buttons, tabs, lists):** **Fira Sans** (`FiraSans-Regular.ttf`, `FiraSans-SemiBold.ttf`, `FiraSans-Bold.ttf`), assigned as `theme.default_font` in `UiTheme`.
  3. **Role 3 (Log, Transcript, `stat` peek, commands):** **JetBrains Mono** (`JetBrainsMono-Regular.ttf`, `JetBrainsMono-Bold.ttf`), returned by `HudStyle.monospace()`.
- **DejaVu Sans Mono** (`assets/ui/fonts/DejaVuSansMono.ttf`) remains shipped solely as `ShippedFonts.SYMBOLS`, the sealed Unicode fallback for every font so no control ever queries system fonts.
- `HudStyle.embolden()` uses the real shipped Bold cuts (`UI_BOLD`, `TITLE_BOLD`, `BOLD`) when matching one of the three faces.

## Why
The user wanted an unmistakably Tolkien title voice ("Red Book" serif) paired with crisp high-density UI legibility (Fira Sans) and sharp tabular/log scanning (JetBrains Mono), all bundled inside the release so every platform renders identically.

## Consequences
- `ShippedFonts` (`src/runtime/hud/shipped_fonts.gd`) seals all shipped faces with `allow_system_fallback = false` and `SYMBOLS` fallback.
- `assets/ui/hud_theme.tres` is baked with Fira Sans as `default_font` and Spectral SemiBold on `HudTitle` and `Window`.
- Updates `docs/current/ui-style.md` §2.1, `data/asset-provenance.json`, and `NOTICE.md`.

## Sources
UX & UI discussion 2026-12-12 (`storage/ux-ui-2026-12-12/ux-ui-master-spec-and-plan.md`); `src/runtime/hud/shipped_fonts.gd`; `src/runtime/hud/ui_theme.gd`.
