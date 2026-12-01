---
id: "FIX.739"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: d913f705d (2026-11-30) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.739 — Windows fit the free region beside the room panel: size classes, reflow before clamp, a strict region smoke
## Goal and scope

The user, 2026-11-30 (via the coordinator, the laptop channel): a Codex review of the UI dialogs, to be turned into tickets, one per root cause, with an order. The review: `docs/reviews/mume3d-dialogs-ux-review.pdf` (8 pages, main aa61ddb92). Order of the set: FIX.739 and FEAT.431 together (tried first on the shop, Log off and Settings, as the review proposes), then FEAT.432, FEAT.433, FEAT.434, FEAT.435, FEAT.436, FEAT.437, FEAT.438.

At 1280 × 800 a widened room panel pushes windows past the screen: the review's layout probe measured the shop
68 px and the account (character) picker 118 px past the right edge, so their controls can become unreachable.
`tests/window_region_smoke.gd` passes (143 checks) because its assertion lets a window overflow when its minimum size
is larger than the free region. Root cause: a window's preferred size is placed, then clamped; nothing reflows.

Wanted (review page 2, "Fit before placement"): three size classes, the preferred width and height being limits:
- compact decisions 360–480 logical px, height of the content (login, rent, reconnect, consent, confirmations);
- lists and inspectors 520–760 px, bounded by the space beside the room information;
- workspaces 760–1040 px where there is room (Settings, Character/Inventory, trade, the transcript).
Each with a fixed header and footer and a scrolling body. Before clamping to the free region a window reflows: it
collapses optional columns, stacks side panes, and below about 680 px drops side previews. Over-tall shells shrink to
their content (Comfort, the 470 px sell and repair panes, Trophies' fixed height when empty).
Owned: WindowPlace / SheetHost and the dialog region (FIX.451's rule stays: never over the room panel).

Standing references: docs/current/ui-style.md, docs/current/hud-and-input.md, ADR 0016, ADR 0165. Colours from HudStyle, never literals; no new play-mode tooltips; the room panel is never covered (the large map excepted).

## Acceptance

- No window's controls fall outside the free region at 1280 × 800 and 1920 × 1080, with the room panel at its default and
  widened width, and at the largest UI scale.
- window_region_smoke fails on any overflow (the minimum-size exception is gone) and covers the shop and the account picker.
- Short panes are no taller than their content.

## Validation

window_region_smoke (strict), the affected windows' smokes, captures with hud_capture.gd --windows at 1280x800 and 1920x1080, quick_gate.

## Decisions and evidence

Review pages 1, 2 and 8 (verification baseline). Related: FIX.451 (windows stand in the dialog region).

The user, 2026-11-30, in the UI fixes session: "We need to differentiate here. Some windows are more important then
room info, or are drawn long before it appears. Character list (account screen) Comes BEFORE the room info appears."
Then: "only windows that are drawn before the user logged in may be drawn in full. Idea - each window may offer max and
minimal sizes. Add min and max button on top right. Default when logged in - min, default when offline - max". Asked
whether the large size may cover the room info: "Large may cover room". Recorded as ADR 0194.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: branch fix/window-fit-739
Implemented: the fit contract (WindowPlace.place() tells a window room() before measuring it; HudStyle size classes
  and fitted_width()); the shop (Show pane under the stock when narrow), Keys and aliases (pickers on their own row)
  and the account screen's read-only view during play (secondary columns narrowed) fit beside the room panel at
  1280 x 800 with the panel at 45 %; the account menu and the offline profiles, drawn before login, keep their full
  size. ADR 0194's two sizes: large_region(), the head's size button, default small online in the game, large offline
  and before login. window_region_smoke strict (no overflow exception); new window_fit_smoke over both screens, both
  room shares, both sizes and the size button.
Validation: window_fit_smoke, window_region_smoke and the windows' smokes; quick_gate
Next action: land; then FEAT.431
Blockers / unverified: the largest UI scale and "short panes no taller than their content" (Comfort, the sell and
  repair panes, Trophies) are not done here: left for FEAT.431's shared shell. No captures taken.
