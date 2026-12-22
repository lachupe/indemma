---
id: "FEAT.236"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.236 — Ratchet: no colour literal or HudStyle colour constant in the HUD folder
## Goal and scope

491 uses of `HudStyle.TEXT/DIM/...` constants and about 190 colour literals do not follow a palette change (52 token uses do). Add a ratchet: no colour literal and no `HudStyle.TEXT`-style constant in `src/runtime/hud/`; the count only goes down, then files move to tokens by group, ending at 0. Same ratchet pattern as FEAT.147, no code overlap.
Files: tests/architecture_smoke.gd and its allowlist, then `src/runtime/hud/` by file group.

## Acceptance

- The ratchet fails on any new literal or constant use; the count only goes down and ends at 0.
- Switching to the Classic palette recolours every piece.

## Validation

The ratchet itself in the quick gate; a Classic-palette capture beside charcoal (follow-up capture 8).

Source: Fable UI/UX review 2026-11-12, T12. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions (decided by Fable, 2026-11-12, user asleep)

1. Two architecture_smoke kinds, per-file counts in the allowlist: `hud_colour_literal` (Color(0.1, / Color("#.. /
   Color8( / Color.WHITE / "#rrggbb" in src/runtime/hud/) and `hud_colour_const` (HudStyle.GROUND, DENSE, EDGE, TEXT,
   DIM, TITLE, WARNING, DANGER, ACCENT, SOFT, FAINT in src/runtime/hud/), frozen after this package's conversions; the
   FIX.453 file group converted now, the rest by later packages, to 0.
2. Not counted for literals: hud_palette_presets.gd and hud_palette.gd (the palette itself; MAGENTA for an unknown token
   stays) and hud_style.gd (fade(), CLEAR and the constants). hud_style.gd's constants go, with tests/hud_palette_smoke's
   hold on them, once hud_colour_const is 0.
3. Fades are HudStyle.fade(alpha) (white only); Color.TRANSPARENT is HudStyle.CLEAR; a tinted ground is
   HudStyle.ground(control, token, alpha).

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-3 worker)
Commit: fix/ui-package-3 (stacked on fix/ui-package-2)
Implemented: the ratchet (frozen 2026-11-12: 127 literals in 37 files, 425 constant uses in 58 files); the FIX.453 group
converted; every white fade in the folder through HudStyle.fade(). HudStyle.ink(null, token) now reads the project
theme (follows a palette change) for static builders.
Validation: architecture_smoke in the quick gate; a Classic-palette capture beside charcoal is still to take
(follow-up capture 8). The ratchet also counts Color.html(, from_hsv(, from_string(, hex( (Fable's review): 127 literals.
Next action: next file groups to tokens (minimap, vital_bar, item_glyphs, smart_panel, room_list, info_bar's
remaining DIM/TEXT), lowering the allowlist each time; then delete hud_style.gd's colour constants.
Blockers / unverified: none
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by d92870c80 and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
