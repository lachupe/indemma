---
id: "FIX.453"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.453 — State colours from palette tokens only
## Goal and scope

Bright colours outside the palette show in play: "wimpy" in light blue, "aggressive" in a red-framed pill, mint-green mode letters, the bright-green floating tell, slate-blue "auto" log lines, bright-green freshness dots (every dot the same, so no information), saturated blue cell icons (`05-*`, `00-before-login.png`, `17-log-off-dialog.png`, `11-sheet-character.png`). All state colours come from `good / partial / warning / danger / accent / text_dim`; cool blues only for mana and map water.
Files: mode_badges.gd, mode_letters.gd, info_bar.gd, floating_messages.gd, character_sheet_window.gd, item_slot.gd, examine_popup.gd, group_frames.gd, account_screen.gd, item_tooltip.gd, features/console_panel.gd.
Overlaps FEAT.58 (examine condition colours), FEAT.195 (detached state uses `partial`).

## Acceptance

- Mood and mode words, friend/keeper names, freshness, item condition, follow state, tells, "auto" lines and timestamps use only the tokens above.
- No blue outside mana and map water; one green/amber/red triple.

## Validation

A rule test (no literal colours in the listed files, see FEAT.236 for the ratchet); shots of HUD, sheet and log; a live check per docs/manual/live-play.md (branch docs/live-play-manual).

Source: Fable UI/UX review 2026-11-12, T6. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions (decided by Fable, 2026-11-12, user asleep)

1. Mood and spellcasting words: wimpy, prudent, defensive, thorough `text_dim`; normal `text`; brave, aggressive
   `warning`; berserk, quick, fast, paranoid `danger`; not said `unknown`. A highlighted cell on the bare row is the
   neutral `surface_dense` ground with the `outline` edge, the word alone coloured (no red-framed pill).
   **Overridden for the status line:** the user, 2026-11-12: keep mood, spellcasting and alertness as designed;
   colours must stand out ("Keep mood, spellcasting and alertness as designed. The colours need to stand out and be
   noticeable, even just in the corner of an eye. The rest may follow the guidelines. Font, size, etc."). Branch
   fix/ui-followups-1112 restores the HUD v1 round 3 colours as tokens `mood_cool` / `mood_normal` / `mood_unsaid`
   (both presets) plus `danger` and `warning`, and the highlighted cell's own-colour ground (0.22) and edge (0.55);
   OB/DB/PB untouched (still the open question below).
   **And readable over daylight:** the user, 2026-11-12 ~10:30, on the live check (shots 30/31, OB/DB/PB, the
   player's name and the C·R·S·W letters very low contrast in daylight, both palettes): "Yes, make them stand out"
   (overrides Fable). Same branch: the status line's cells and dots, the figures' numbers and the hero's name and
   level get a 4 px dark outline (token `glance_outline`, HudStyle.glance()); OB/DB/PB keep their designed hues,
   DB's slate blue and the rose/fell pair, now tokens `figure_ob/db/pb`, `figure_rose/fell` (literals out of the
   ratchet); the figures' freshness alphas 1.0 / 0.85 / 0.72 (were 0.85 / 0.6 / 0.38). Then the user, same day:
   "We can make the HUD elements background darker. Gradually more dark and place most important things closer to
   the corners": a darker ground rather than brighter ink, so the status block (Hud.corner_ground), the C·R·S·W
   letters and the hero's name stand on `HudStyle.corner_ground()`: the new token `surface_corner` at
   `HudFade.CORNER_GROUND_ALPHA` 0.85, darkest in the block's screen corner, easing out sideways and keeping 65-80%
   upward (HudFade.reach). The letters keep `off` / `unknown`. This answers the open question below: the hues stay,
   as tokens.
2. Mode letters and the effects strip: on `good`, partial `partial`, off `off`, unknown `unknown`; a friend's name `good`,
   a keeper's `title`.
3. Freshness dots: fresh a filled `good` dot, aging a `partial` ring half filled, stale a filled `danger` dot, never a
   hollow `text_dim` ring (shape and colour).
4. Item condition (doll bar, examine bar): `good` / `partial` / `danger`. Follow state: following `good`, lost
   `partial`, left or dead `off` (a dead member's tint: `off` darkened 0.25 as a modulate, since a multiply by plain
   `off` does not grey; Fable's review), refusing `warning`. A picked row's ground is `accent` at
   HudStyle.PICKED_ALPHA (0.30), a flash `partial` at HudStyle.FLASH_ALPHA (0.45), each over the line's `surface`; no
   new token.
5. The floating tell `title` with the `shadow` outline; a magic item's words `accent`; the account screen's playing
   character `good`.
6. The Log: the client's own lines (notices, replies, echoes, "(auto: ...)") and the timestamps take `text_dim` at full
   strength from the palette when written (HudStyle.markup_colour()); they stay as visible as before. Known limit: a
   palette change recolours the lines written after it, not those already shown.
7. White fades are HudStyle.fade(alpha) (white only); text outlines the `shadow` token.

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-3 worker)
Commit: fix/ui-package-3 (stacked on fix/ui-package-2)
Implemented: the decisions above in mode_badges, mode_letters, effects_strip, stats_bar, info_bar, floating_messages,
character_sheet_window (Dot), item_slot, examine_popup, item_tooltip, group_frames, order_bar, account_screen,
features/console_panel (+ session/auto_commands, app callers); label colours in these files through HudStyle.text().
Validation: quick_gate + handover_check on arch; before/after pictures in storage-notes/ui-package-3-2026-11-12/.
Next action: morning live check (no Idwar tonight): the status line's mood/effort words and highlight, mode letters,
a tell floating, the sheet's dots, the Log's (auto) lines and timestamps, the group's follower lines.
Blockers / unverified:
- Open question for the user (Fable's review): the status line's figure names keep their own hues, DB slate blue
  (stats_bar.gd NAME_HUES) and a second green/red pair for a figure that rose or fell (RISE_TINT, FALL_TINT). They break
  "no blue outside mana and water; one green/amber/red triple", but were a deliberate earlier choice: keep, or move to
  tokens? Counted in the ratchet meanwhile.
- Follow-up: danger words at 11 px are not bold yet (the status line's berserk/quick, the Log's refused client command
  replies in `danger`, command_runner.gd); bolding changes the measured cells' widths.
- Left out on purpose: the action bar's blue cell icons are pack pictures (artwork), not code colours; the asset work
  owns them.
- Known limits: the Log's ground can be set under alpha 0.6 (log_alpha), where `text_dim` breaks style rule 2; the
  effects strip's "+n" and unknown cells are painted at start and on refresh, not on a palette change alone.
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by 036de3099 and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
