# 0342 — Subtle procedural window ornaments follow character side (White Side vs Dark Side) and palettes use a lifted 3-tier surface ramp
Status: superseded by 0489
Date: 2026-12-12   Decided by: the user
Tags: hud, palette, theme, settings, ui   Tickets: FEAT.493

## The user's words
> Palette and colours
> I like the contrast, colours approach.
> I like clean split in the interfaces.
> This we should apply

> What i did like was the menu block with background and some surrounding.
> WHAT ABOUT SOME ORNAMENT?
> Ornament for the windows? Small little tolkien touches?
> May be white side vs dark side,depending on the character?

## Context
ADR 0301 rejected an earlier heavy ornament draft ("The ornaments do not fit much i think. Lets skip them for now") and noted that ornaments could return later. On 2026-12-12, side-by-side palette contrast comparisons and thin 1–2 px procedural architectural ornament mockups were reviewed with the user.

## Decision
- **Subtle procedural Tolkien window ornaments (Option A — Engraved Book-Frame / Iron Plate)** are drawn directly in `HudStyle.window_ground()` and `HudStyle.draw_rule_beside()` strictly in the border's muted metal tokens (never bright `focus` or loud red, zero texture bloat, crisp at every UI scale):
  - **Free Peoples (White Side):** `4 px` corners, whisper-quiet `1 px` inner folio hairline (`4.5 px` inset, `28%` alpha), tonal corner ticks with tiny `2.2 px` brass/silver/pine corner dots, and a tight `4 px` diamond knot breaking the title rule.
  - **Dark Side (Orcs, Trolls, Black Númenóreans):** tighter `2 px` corners, recessed cold-iron inner seam (`ornament_dark` muted forged steel), chamfered iron corner ticks with subtle rivets, and a narrow muted iron spear-diamond on the title rule.
- **Automatic character side:** Under `Settings › Interface › Window ornaments`, the default **`Auto (character side)`** reads the player's side from the single existing owner `FriendRules.side` (`"free"` vs `"shadow"`, backed by `data/races.json`). Players may override to **`Free Peoples`**, **`Dark Side`**, or **`Off`**.
- **Lifted 3-tier surface ramp & clean split:** `data/ui/tokens.json` and the three offered palettes (Westmarch, Imladris, Gondor) carry distinct `surface_well`, `surface_window`, `surface_raised`, `button_primary`, and `ornament_dark` tokens, all meeting WCAG contrast and colour-blind floors (`tests/test_ui_theme_files.py`). Settings uses a recessed `surface_well` category rail with a single active highlight, tightens its left edge to `EDGE_PAD` right of the Avatar/Log column, widens `ROW_MOST` to `680 px`, and extends vertically down to `screen.y - bottom_band - MARGIN`.
- **Top-right Menu block backing:** The top-right utility cluster (`SoundStrip`, `EdgeMenu`, `GameClock`) stands on a dark `surface_dense` ground with a subtle `1 px` `outline` border.

## Why
Restrained 1–2 px procedural corner clasps and title dividers give windows authentic Middle-earth character that adapts to whether you play Free Peoples or Dark Side, without sacrificing reading space, performance, or legibility.

## Consequences
- **Supersedes** the "no ornaments" clause of ADR 0301 (`docs/adr/0301-three-palettes-westmarch-the-default-no-ornaments-and-no-frame-levels.md`); Westmarch as default and the three offered palettes remain unchanged.
- `UiTheme.write()` writes `ornament_kind` under `UiTheme.TOKEN_TYPE` so every window and popup follows ornament changes through the single `ui.look` path.
- `HudPalette` persists `ornaments` beside `preset` in user settings.

## Sources
UX & UI discussion 2026-12-12 (`storage/ux-ui-2026-12-12/ux-ui-master-spec-and-plan.md`); `src/runtime/hud/hud_style.gd`; `src/runtime/hud/hud_palette.gd`; `src/runtime/session/friend_rules.gd`.
